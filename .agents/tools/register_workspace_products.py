"""Agrega productos adjudicados al manifiesto vigente, después del commit."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

MANIFEST = '.agents/workspace/build-engineering/manifest.json'


def register(root, plan):
    root = root.resolve()
    def git(*args):
        return subprocess.check_output(['git', *args], cwd=root)
    head = git('rev-parse', 'HEAD').decode().strip()
    subprocess.run(['git', 'merge-base', '--is-ancestor', plan['head'], head],
                   cwd=root, check=True)
    path = root / MANIFEST
    old = git('show', head + ':' + MANIFEST)
    if path.resolve() != path or path.read_bytes() != old:
        raise ValueError('Manifiesto vigente distinto de HEAD')
    record = json.loads(old)
    existing = {r['path'] for r in record['artifacts']}
    changes = {r['path']: r for r in plan['changes']}
    for rel in plan['register']:
        if rel in existing or rel not in changes:
            raise ValueError('Registro duplicado o sin adjudicación: ' + rel)
        file = root / rel
        if file.resolve() != file or not file.is_file():
            raise ValueError('Ruta indirecta o ausente: ' + rel)
        data = git('show', head + ':' + rel)
        digest = hashlib.sha256(data).hexdigest()
        if data != file.read_bytes() or digest != changes[rel]['after']['sha256']:
            raise ValueError('Postimagen distinta: ' + rel)
        record['artifacts'].append(dict(
            id='build-engineering/' + rel, path=rel,
            type=file.suffix.lstrip('.') or 'text', role='evidencia W03 inc-0009',
            size=len(data), sha256=digest, provenance='XPR-W03-BUILD-0018-01',
            revision=head, status='verified_local_identity',
            disposition='PRESERVED_AS_EVIDENCE', location=rel,
            recovery='git show ' + head + ':' + rel, access='public'))
        existing.add(rel)
        if rel.startswith('doc/') and rel not in record['target_authorities']:
            record['target_authorities'].append(rel)
    path.write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
    return {'revision': head, 'prior_records': len(json.loads(old)['artifacts']),
            'new_records': len(plan['register']),
            'sha256': hashlib.sha256(path.read_bytes()).hexdigest()}


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('root', type=Path)
    p.add_argument('plan', type=Path)
    p.add_argument('--plan-sha256', required=True)
    a = p.parse_args()
    raw = a.plan.read_bytes()
    if hashlib.sha256(raw).hexdigest() != a.plan_sha256:
        p.error('Identidad de adjudicación distinta')
    print(json.dumps(register(a.root, json.loads(raw)), indent=2))
