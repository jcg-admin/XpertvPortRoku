"""Cualificación independiente de empaquetado, sin ejecutar originales."""
import argparse
import ast
import copy
import hashlib
import json
import platform
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
import zlib
from pathlib import Path, PurePosixPath

PREFIX = 'XuperTV Roku vmanguangua fixed'
ORIGINALS = ('XuperTV-v3-fixed.zip', 'XuperTV-vManguangua-fixed.zip')
BASE = '1c03939ffd9e06398843fd80c1218ef7a98b277f'
LOCAL = '2eb0c34db5a7731906fabbeff70cb10de9890f66'
INTEGRATED = '6815806fabc30afd7ca6c1588b4521e9b872d566'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def validate_zip(path, expected):
    # Rechazar rutas y duplicados antes de leer el contenido.
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        for name in names:
            parts = name.split('/')
            if (PurePosixPath(name).is_absolute() or '\\' in name
                    or ':' in parts[0] or any(p in ('', '.', '..') for p in parts)):
                raise ValueError('Ruta no admitida')
        if len(names) != len(set(names)) or set(names) != set(expected):
            raise ValueError('Inventario distinto')
        if archive.testzip() is not None:
            raise ValueError('CRC')
        for name in names:
            if archive.read(name) != expected[name]:
                raise ValueError('Contenido distinto: ' + name)


def git(root, *args):
    return subprocess.check_output(['git', '-C', str(root), *args],
                                   timeout=30)


def describe(data):
    return {'bytes': len(data), 'sha256': sha(data)}


def manifest_fields(data):
    return dict(line.split('=', 1) for line in data.decode().splitlines()
                if '=' in line)


def metadata(path):
    raw = path.read_bytes()
    with zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None
        entries = []
        for info in archive.infolist():
            content = archive.read(info)
            header = struct.unpack_from('<4s5H3I2H', raw, info.header_offset)
            assert header[0] == b'PK\x03\x04'
            offset = info.header_offset + 30 + header[-2] + header[-1]
            compressed = raw[offset:offset + info.compress_size]
            levels = []
            if info.compress_type == zipfile.ZIP_DEFLATED:
                for level in range(10):
                    codec = zlib.compressobj(level, zlib.DEFLATED, -15)
                    if codec.compress(content) + codec.flush() == compressed:
                        levels.append(level)
            entries.append(dict(name=info.filename, **describe(content),
                                crc32=f'{info.CRC:08x}',
                                compressed_bytes=info.compress_size,
                                compressed_sha256=sha(compressed),
                                compression=info.compress_type,
                                matching_deflate_levels=levels,
                                date_time=list(info.date_time),
                                create_system=info.create_system,
                                create_version=info.create_version,
                                extract_version=info.extract_version,
                                flag_bits=info.flag_bits,
                                external_attr=info.external_attr,
                                internal_attr=info.internal_attr,
                                local_header_offset=info.header_offset,
                                local_extra=raw[offset-header[-1]:offset].hex(),
                                central_extra=info.extra.hex(),
                                comment=info.comment.hex()))
        return dict(**describe(raw), entries=entries,
                    comment=archive.comment.hex(),
                    manifest=manifest_fields(archive.read('manifest')))


def historical_matches(root, originals):
    # La identidad de un blob no acredita que se haya usado para construir.
    expected = {}
    for name in ORIGINALS:
        with zipfile.ZipFile(originals / name) as archive:
            expected[name] = {PREFIX + '/' + p: hashlib.sha1(
                b'blob ' + str(len(archive.read(p))).encode() + b'\0'
                + archive.read(p)).hexdigest() for p in archive.namelist()}
    outcomes = {name: [] for name in ORIGINALS}
    for revision in git(root, 'rev-list', BASE).decode().splitlines():
        tree = {}
        for item in git(root, 'ls-tree', '-r', '-z', revision, '--', PREFIX).split(b'\0'):
            if item:
                meta, path = item.split(b'\t', 1)
                tree[path.decode()] = meta.decode().split()[2]
        for name, entries in expected.items():
            same = sorted(p.removeprefix(PREFIX + '/') for p, blob in entries.items()
                          if tree.get(p) == blob)
            outcomes[name].append(dict(revision=revision, count=len(same),
                                       missing_or_different=sorted(
                                           p.removeprefix(PREFIX + '/') for p in entries
                                           if tree.get(p) != entries[p])))
    return outcomes


def stage_and_pack(root, work, revision):
    # Reutilizar la función stage exacta sin cargar el inspector PE dnfile.
    sys.path.insert(0, str(root / 'research'))
    import packages
    import verify
    from contextlib import redirect_stdout
    import io

    source = root / 'build/candidates.py'
    module = ast.parse(source.read_bytes())
    definitions = [node for node in module.body if isinstance(node, ast.FunctionDef)
                   and node.name in {'require', 'run', 'sha', 'describe', 'stage'}]
    assert len(definitions) == 5
    env = dict(ROOT=root, CHANNEL=root / PREFIX,
               PROFILE=json.loads((root / 'build/profile.json').read_bytes()),
               subprocess=subprocess, hashlib=hashlib)
    exec(compile(ast.Module(body=definitions, type_ignores=[]), str(source), 'exec'), env)
    app = work / 'stage'
    sources = env['stage'](app, revision)
    package = work / 'Channel.zip'
    packages.build(app, package)
    expected = dict(packages.members(app))
    validate_zip(package, expected)
    verify.APP = app
    logs = {}
    for mode in ('xml', 'structure', 'resources'):
        buffer = io.StringIO()
        with redirect_stdout(buffer):
            verify.inspect(mode)
        logs[mode] = buffer.getvalue().strip()
    aliases = {}
    for name in ORIGINALS:
        shutil.copyfile(package, work / name)
        aliases[name] = describe((work / name).read_bytes())
        assert (work / name).read_bytes() == package.read_bytes()
    excluded = sorted(p.removeprefix(PREFIX + '/') for p in sources
                      if p.removeprefix(PREFIX + '/') not in expected)
    return dict(revision=revision, input_files=sources,
                stage_function_sha256=sha(ast.get_source_segment(
                    source.read_text(), next(n for n in definitions if n.name == 'stage')).encode()),
                package=metadata(package), aliases=aliases,
                excluded=excluded, static_checks=logs,
                bsc='not executed', brs='not executed')


def run(root, integrated, output):
    originals = {}
    for name in ORIGINALS:
        path = integrated / name
        assert path.read_bytes() == git(root, 'show', BASE + ':' + name)
        originals[name] = metadata(path)
    first, second = [originals[n]['entries'] for n in ORIGINALS]
    assert [x['name'] for x in first] == [x['name'] for x in second]
    installer = (integrated / 'XuperTV-Instalador.exe').read_bytes()
    assert installer == git(root, 'show', BASE + ':XuperTV-Instalador.exe')
    embedded = {n: dict(offset=installer.find((integrated / n).read_bytes()),
                        count=installer.count((integrated / n).read_bytes())) for n in ORIGINALS}
    history = historical_matches(root, integrated)
    # Reusar módulos sólo cuando coinciden las identidades de ambas fuentes.
    reuse = {}
    for name in ('research/packages.py', 'research/verify.py',
                 'build/candidates.py', 'build/profile.json'):
        local_bytes = git(root, 'show', LOCAL + ':' + name)
        assert local_bytes == git(integrated, 'show', INTEGRATED + ':' + name)
        assert local_bytes == (root / name).read_bytes() == (integrated / name).read_bytes()
        reuse[name] = describe(local_bytes)
    repacked = {}
    for name in ORIGINALS:
        revisions = [h['revision'] for h in history[name] if h['count'] == 72]
        assert revisions
        original = integrated / name
        with tempfile.TemporaryDirectory() as directory:
            candidates = []
            for attempt in range(2):
                target = Path(directory) / f'{attempt}.zip'
                with zipfile.ZipFile(original) as reference, zipfile.ZipFile(target, 'x') as dest:
                    dest.comment = reference.comment
                    for info in reference.infolist():
                        data = git(root, 'show', revisions[0] + ':' + PREFIX + '/' + info.filename)
                        assert data == reference.read(info)
                        dest.writestr(copy.copy(info), data, compress_type=info.compress_type,
                                      compresslevel=6)
                assert target.read_bytes() == original.read_bytes()
                candidates.append(describe(target.read_bytes()))
            repacked[name] = dict(source_revision=revisions[0],
                                  all_matching_revisions=revisions,
                                  original_zip_metadata_required=True,
                                  compression_level=6, attempts=candidates,
                                  equal_original_bytes=True)
    builds = []
    for label, repo, revision in [('local', root, LOCAL),
                                  ('integrated', integrated, INTEGRATED)]:
        with tempfile.TemporaryDirectory(prefix='xpr-package-') as a, \
                tempfile.TemporaryDirectory(prefix='xpr-package-') as b:
            one = stage_and_pack(repo, Path(a), revision)
            two = stage_and_pack(repo, Path(b), revision)
            assert one == two
            assert (Path(a) / 'Channel.zip').read_bytes() == (Path(b) / 'Channel.zip').read_bytes()
            comparisons = {}
            candidate = {e['name']: e for e in one['package']['entries']}
            for name, original in originals.items():
                old = {e['name']: e for e in original['entries']}
                comparisons[name] = dict(
                    added=sorted(candidate.keys() - old.keys()),
                    removed=sorted(old.keys() - candidate.keys()),
                    changed=sorted(n for n in candidate.keys() & old.keys()
                                   if candidate[n]['sha256'] != old[n]['sha256']),
                    equal=sorted(n for n in candidate.keys() & old.keys()
                                 if candidate[n]['sha256'] == old[n]['sha256']))
            builds.append(dict(kind=label, repeated_byte_equal=True,
                               comparisons=comparisons, **one))
    results = dict(tools=dict(python=platform.python_version(),
                             zlib=zlib.ZLIB_RUNTIME_VERSION,
                             ffmpeg=subprocess.check_output(['ffmpeg', '-version']).decode().splitlines()[0]),
                   originals=originals, historical_source_matches=history,
                   original_content_changes=[a['name'] for a,b in zip(first,second)
                                             if a['sha256'] != b['sha256']],
                   embedded_byte_search=embedded, builds=builds,
                   reused_source_identities=reuse, historical_repack=repacked,
                   limits=['no historical compressor provenance',
                           'byte search is not CLR resource-table validation',
                           'package only: no bsc, brs, PE compilation or Roku OS',
                           'no candidate binaries published'])
    output.write_text(json.dumps(results, ensure_ascii=False, indent=2, sort_keys=True) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('local', 'integrated', 'output'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    run(args.local.resolve(), args.integrated.resolve(), args.output.resolve())
