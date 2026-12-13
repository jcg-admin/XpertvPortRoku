"""Construir un ZIP histórico desde Git y un perfil declarativo 1.0.0."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import zipfile
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'inc-0009'))
from package_characterize import validate_zip

SOURCE_ROOT = 'XuperTV Roku vmanguangua fixed'
MAX_ENTRIES = 128
MAX_MEMBER = 2 * 1024 * 1024
MAX_TOTAL = 8 * 1024 * 1024
MAX_ARCHIVE = 8 * 1024 * 1024
MAX_RATIO = 64
TOP_LEVEL = {'source', 'components', 'images', 'rsc'}
ARTIFACTS = {'ART-003': '47', 'ART-004': '49'}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def validate_names(names):
    require(0 < len(names) <= MAX_ENTRIES, 'Cantidad de entradas')
    seen = set()
    for name in names:
        require(isinstance(name, str) and name.isascii(), 'Nombre no ASCII')
        parts = name.split('/')
        require(all(re.fullmatch(r'[A-Za-z0-9_.-]+', p) and
                    p not in ('.', '..') and not p.endswith('.')
                    for p in parts), 'Ruta insegura: ' + name)
        require(name == 'manifest' or
                (len(parts) > 1 and parts[0] in TOP_LEVEL),
                'Ruta fuera del canal: ' + name)
        folded = name.casefold()
        require(folded not in seen, 'Colisión: ' + name)
        seen.add(folded)
    require('manifest' in names, 'Manifest ausente')
    for name in seen:
        parts = name.split('/')
        require(not any('/'.join(parts[:i]) in seen
                        for i in range(1, len(parts))), 'Colisión de prefijo')


def validate_profile(profile):
    require(profile.get('schema_version') == '1.0.0' and
            profile.get('kind') == 'historical' and
            profile.get('id') in ARTIFACTS, 'Perfil no admitido')
    require(profile.get('source_root') == SOURCE_ROOT and
            profile.get('compression_level') == 6, 'Parámetros de perfil')
    revision = profile.get('source_revision', '')
    require(bool(re.fullmatch('[0-9a-f]{40}', revision)), 'Revisión no fijada')
    entries = profile['entries']
    require(len(entries) == 72, 'Inventario histórico: 72 entradas')
    validate_names([e['name'] for e in entries])
    total = 0
    for entry in entries:
        require(entry['revision'] == revision and
                entry['path'] == SOURCE_ROOT + '/' + entry['name'],
                'Origen distinto del miembro')
        require(bool(re.fullmatch('[0-9a-f]{40}', entry['blob'])) and
                bool(re.fullmatch('[0-9a-f]{64}', entry['sha256'])),
                'Identidad de miembro inválida')
        size = entry['bytes']
        require(type(size) is int and 0 <= size <= MAX_MEMBER,
                'Límite de miembro')
        total += size
        require(total <= MAX_TOTAL, 'Límite total')
        require(entry['flag_bits'] == 0 and entry['compression'] == 8 and
                entry['local_extra'] == entry['central_extra'] == '',
                'Flags, compresión o extras no cualificados')
        require(entry['create_system'] == 0 and
                entry['create_version'] == entry['extract_version'] == 20,
                'Versión ZIP no cualificada')
        require(len(bytes.fromhex(entry['comment'])) <= 65535,
                'Comentario de miembro')
    require(len(bytes.fromhex(profile['archive_comment'])) <= 65535,
            'Comentario del ZIP')
    require(profile['manifest'].get('build_version') == ARTIFACTS[profile['id']],
            'Versión de manifest')


def validate_candidate(path, expected):
    require(path.stat().st_size <= MAX_ARCHIVE, 'Límite de contenedor')
    with zipfile.ZipFile(path) as archive:
        infos = archive.infolist()
        validate_names([i.filename for i in infos])
        total = 0
        for info in infos:
            total += info.file_size
            require(info.file_size <= MAX_MEMBER and total <= MAX_TOTAL,
                    'Límite de expansión')
            require(info.file_size <= MAX_RATIO * max(1, info.compress_size),
                    'Relación de expansión')
    validate_zip(path, expected)


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args], timeout=30)


def load_sources(repo, profile):
    expected = {}
    for entry in profile['entries']:
        spec = entry['revision'] + ':' + entry['path']
        row = git(repo, 'ls-tree', entry['revision'], '--', entry['path'])
        meta, path = row.rstrip(b'\n').split(b'\t', 1)
        mode, kind, blob = meta.decode().split()
        require(path.decode() == entry['path'] and mode in ('100644', '100755')
                and kind == 'blob' and blob == entry['blob'],
                'Objeto Git distinto: ' + entry['name'])
        size = int(git(repo, 'cat-file', '-s', spec))
        require(size == entry['bytes'] and size <= MAX_MEMBER, 'Tamaño Git')
        content = git(repo, 'cat-file', 'blob', blob)
        require(len(content) == size and digest(content) == entry['sha256'],
                'SHA-256 de miembro distinto: ' + entry['name'])
        expected[entry['name']] = content
    manifest = {}
    for line in expected['manifest'].decode('utf-8').splitlines():
        if '=' in line:
            key, value = line.split('=', 1)
            require(key not in manifest, 'Clave manifest duplicada')
            manifest[key] = value
    require(manifest == profile['manifest'], 'Contenido manifest distinto')
    for value in manifest.values():
        if value.startswith('pkg:/'):
            require(value[5:] in expected, 'Recurso de manifest ausente')
    return expected


def build(repo, profile, output):
    validate_profile(profile)
    require(not output.exists() and not output.is_symlink(), 'Destino existente')
    expected = load_sources(repo, profile)
    # Publicar sólo tras verificar el candidato, sin reemplazar un destino.
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        candidate = Path(tmp) / 'candidate.zip'
        with zipfile.ZipFile(candidate, 'x', allowZip64=False) as archive:
            archive.comment = bytes.fromhex(profile['archive_comment'])
            for entry in profile['entries']:
                info = zipfile.ZipInfo(entry['name'], tuple(entry['date_time']))
                for field in ('create_system', 'create_version', 'extract_version',
                              'flag_bits', 'external_attr', 'internal_attr'):
                    setattr(info, field, entry[field])
                info.extra = bytes.fromhex(entry['central_extra'])
                info.comment = bytes.fromhex(entry['comment'])
                archive.writestr(info, expected[entry['name']],
                                 compress_type=entry['compression'],
                                 compresslevel=profile['compression_level'])
        validate_candidate(candidate, expected)
        with zipfile.ZipFile(candidate) as archive:
            require(archive.namelist() == list(expected), 'Orden de miembros')
            for info, entry in zip(archive.infolist(), profile['entries']):
                require(info.flag_bits == entry['flag_bits'] and
                        list(info.date_time) == entry['date_time'] and
                        info.extra.hex() == entry['central_extra'] and
                        info.comment.hex() == entry['comment'] and
                        info.external_attr == entry['external_attr'] and
                        info.internal_attr == entry['internal_attr'] and
                        info.create_system == entry['create_system'] and
                        info.create_version == entry['create_version'] and
                        info.extract_version == entry['extract_version'] and
                        info.compress_type == entry['compression'],
                        'Metadatos emitidos distintos')
        os.link(candidate, output)
    return dict(id=profile['id'], entries=len(expected),
                size=output.stat().st_size, sha256=digest(output.read_bytes()),
                python=sys.version.split()[0], zlib=zlib.ZLIB_RUNTIME_VERSION)


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, 'Clave JSON duplicada')
        result[key] = value
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'profile', 'output'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    try:
        profile = json.loads(args.profile.read_text(encoding='utf-8'),
                             object_pairs_hook=unique_object)
        print(json.dumps(build(args.repo.resolve(), profile,
                               args.output.absolute()), sort_keys=True))
    except (ValueError, KeyError, TypeError, OSError, RuntimeError,
            subprocess.SubprocessError, zipfile.BadZipFile) as error:
        print(f'Construcción rechazada: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
