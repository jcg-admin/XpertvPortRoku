"""Derivar perfiles de los metadatos persistidos, sin abrir los ZIP."""
import argparse
import json
import hashlib
import subprocess
from pathlib import Path

PREFIX = 'XuperTV Roku vmanguangua fixed'
ARTIFACTS = {'ART-003': 'XuperTV-v3-fixed.zip',
             'ART-004': 'XuperTV-vManguangua-fixed.zip'}
FIELDS = ('name', 'bytes', 'sha256', 'date_time', 'create_system',
          'create_version', 'extract_version', 'flag_bits', 'external_attr',
          'internal_attr', 'local_extra', 'central_extra', 'comment',
          'compression')


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args], timeout=30)


def write(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2,
                               sort_keys=True) + '\n', encoding='utf-8')


def extract(repo, report, output):
    raw = report.read_bytes()
    old = json.loads(raw)
    output.mkdir(parents=True, exist_ok=True)
    oracle = {}
    for artifact, name in ARTIFACTS.items():
        source = old['originals'][name]
        history = old['historical_repack'][name]
        revision = history['source_revision']
        entries = []
        for entry in source['entries']:
            member = {key: entry[key] for key in FIELDS}
            path = PREFIX + '/' + entry['name']
            blob = git(repo, 'rev-parse', revision + ':' + path).decode().strip()
            data = git(repo, 'cat-file', 'blob', blob)
            if hashlib.sha256(data).hexdigest() != entry['sha256']:
                raise ValueError('Blob distinto: ' + path)
            if 6 not in entry['matching_deflate_levels']:
                raise ValueError('Nivel no acreditado: ' + path)
            member.update(path=path, revision=revision, blob=blob)
            entries.append(member)
        profile = dict(schema_version='1.0.0', kind='historical',
                       id=artifact, source_revision=revision,
                       compression_level=6, archive_comment=source['comment'],
                       source_root=PREFIX, entries=entries,
                       manifest=source['manifest'],
                       metadata_source_sha256=hashlib.sha256(raw).hexdigest())
        write(output / (artifact + '.json'), profile)
        oracle[artifact] = dict(original=name, size=source['bytes'],
                                sha256=source['sha256'])
    write(output / 'acceptance-oracle.json', oracle)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'report', 'output'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    extract(args.repo, args.report, args.output)
