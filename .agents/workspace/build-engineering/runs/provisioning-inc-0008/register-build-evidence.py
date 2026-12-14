"""Registra el candidato ya adjudicado, después de su commit integrado.

No aplicar el manifiesto de una revisión experimental. La revisión
recuperable es el HEAD efectivo del commit que incorpora el candidato.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

BASE = 'fa457fcc2133bd1cda2fe586c27dec037a9c1e6d'
MANIFEST = '.agents/workspace/build-engineering/manifest.json'
FINDING2 = ".agents/workspace/build-engineering/findings/worker03-inc0008.md"
FINDING = '.agents/workspace/build-engineering/findings/worker03-inc0007.md'
DOC = 'doc/channel/declarative-build.rst'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def register(root, identities):
    root = root.resolve()
    def git(*args):
        return subprocess.check_output(['git', *args], cwd=root)
    revision = git('rev-parse', 'HEAD').decode().strip()
    subprocess.run(['git', 'merge-base', '--is-ancestor', BASE, revision],
                   cwd=root, check=True)
    if identities['head'] != BASE:
        raise ValueError('Referencia distinta')
    manifest = root / MANIFEST
    old = git('show', BASE + ':' + MANIFEST)
    if manifest.read_bytes() != old or git('show', revision + ':' + MANIFEST) != old:
        raise ValueError('Manifiesto previo distinto; conciliar sin sobrescribir')
    record = json.loads(old)
    selected = [c for c in identities['changes'] if c['path'] in (FINDING, FINDING2, DOC)
                or c['path'].startswith('build/declarative/')]
    if not {FINDING, FINDING2, DOC} <= {c['path'] for c in selected}:
        raise ValueError('Faltan las autoridades nuevas')
    for c in identities['changes']:
        rel = c['path']
        path = root / rel
        if path.resolve() != path:
            raise ValueError(f'Ruta indirecta: {rel}')
        data = git('show', revision + ':' + rel)
        if path.read_bytes() != data or sha(data) != c['after']['sha256']:
            raise ValueError(f'Postimagen distinta: {rel}')
    existing = {a['path'] for a in record['artifacts']}
    for c in selected:
        rel = c['path']
        if rel in existing:
            raise ValueError(f'Registro duplicado: {rel}')
        data = git('show', revision + ':' + rel)
        record['artifacts'].append({
            'id': 'build-engineering/' + rel, 'path': rel,
            'type': Path(rel).suffix.lstrip('.') or 'text',
            'role': 'candidato o evidencia W03 inc-0008',
            'size': len(data), 'sha256': sha(data),
            'provenance': 'XPR-W03-BUILD-0015-01', 'revision': revision,
            'status': 'verified_local_identity',
            'disposition': 'PRESERVED_AS_EVIDENCE', 'location': rel,
            'recovery': 'git show ' + revision + ':' + rel,
            'access': 'public',
        })
    if DOC not in record['target_authorities']:
        record['target_authorities'].append(DOC)
    manifest.write_text(json.dumps(record, indent=2, ensure_ascii=False) + '\n')
    return {'revision': revision, 'old_sha256': sha(old),
            'new_sha256': sha(manifest.read_bytes()), 'new_records': len(selected)}


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('root', type=Path)
    p.add_argument('identities', type=Path)
    a = p.parse_args()
    print(json.dumps(register(a.root, json.loads(a.identities.read_text())), indent=2))
