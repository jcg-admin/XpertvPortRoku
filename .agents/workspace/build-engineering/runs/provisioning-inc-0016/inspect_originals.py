"""Inspección de disponibilidad local, sin ejecutar ni instalar originales."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import zipfile

BASE = Path(__file__).resolve().parents[1]
REQUEST = BASE / 'inc-0014/acquisition-request.json'
ROOTS = ['/mnt/data', '/tmp', '/opt', '/home/oai/.cache', '/home/oai/share',
         '/usr/share', '/usr/local', '/var/cache', '/root/.cache']


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def main():
    req = json.loads(REQUEST.read_bytes())
    rows = req['entries']
    names = {Path(r['file']).name: r for r in rows}
    sizes = {r['size'] for r in rows if 'size' in r}
    hashes = {r['hashes']['sha256']: r for r in rows}
    errors, matches, mismatches = [], [], []
    visited = candidates = 0
    for root in ROOTS:
        if not Path(root).is_dir():
            errors.append({'root': root, 'reason': 'not_present'})
            continue
        for directory, dirs, files in os.walk(root, onerror=lambda e: errors.append(str(e))):
            dirs[:] = [d for d in dirs if d not in ('.git', '__pycache__')]
            for name in files:
                visited += 1
                p = Path(directory) / name
                try:
                    if p.is_symlink() or not p.is_file():
                        continue
                    # Detecta originales renombrados cuando existe tamaño fijado.
                    if name not in names and p.stat().st_size not in sizes:
                        continue
                    candidates += 1
                    sha = digest(p)
                    if sha in hashes:
                        matches.append({'path': str(p), 'file': hashes[sha]['file'], 'sha256': sha})
                    elif name in names:
                        mismatches.append({'path': str(p), 'sha256': sha})
                except OSError as exc:
                    errors.append(str(exc))
    kit = Path('/mnt/data/xpr-w03-inc0016-acquisition-kit/xpr-x02-acquisition-kit.zip')
    with zipfile.ZipFile(kit) as archive:
        members = archive.namelist()
    tools = {name: shutil.which(name) for name in ['python3.12','python3','sphinx-build','plantuml','java','dot','uv']}
    print(json.dumps({'roots': ROOTS, 'files_visited': visited, 'candidate_files_hashed': candidates,
                      'exact_matches': matches, 'named_mismatches': mismatches, 'limitations': errors,
                      'kit': {'sha256': digest(kit), 'members': members}, 'tools': tools,
                      'interpretation': 'local observation only; archives not exhaustively expanded'}, indent=2))


if __name__ == '__main__':
    main()
