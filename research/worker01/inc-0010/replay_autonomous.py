"""Reproducir constructor y contrastar originales sólo después de construir."""
import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

from extract_profiles import extract, write

HERE = Path(__file__).resolve().parent


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(repo, work, reference, output):
    work.mkdir(parents=True, exist_ok=False)
    profiles = work / 'profiles'
    extract(repo, repo / 'research/worker01/inc-0009/package-results.json', profiles)
    for path in profiles.iterdir():
        if path.read_bytes() != (HERE / 'profiles' / path.name).read_bytes():
            raise ValueError('Perfil regenerado distinto')
    results = {}
    # Dos procesos Git independientes, sin archivos extraídos del árbol.
    for attempt in ('one', 'two'):
        destination = work / attempt
        destination.mkdir()
        git_only = destination / 'repo'
        subprocess.run(['git', 'clone', '--no-local', '--no-checkout',
                        str(repo), str(git_only)], check=True, timeout=60)
        subprocess.run(['git', '-C', str(git_only), 'remote', 'remove',
                        'origin'], check=True)
        if sorted(p.name for p in git_only.iterdir()) != ['.git']:
            raise ValueError('Checkout presente')
        for artifact in ('ART-003', 'ART-004'):
            profile = profiles / (artifact + '.json')
            package = destination / (artifact + '.zip')
            raw = subprocess.check_output([sys.executable, '-B',
                str(HERE / 'historical_builder.py'), str(git_only),
                str(profile), str(package)], timeout=90)
            results.setdefault(artifact, []).append(json.loads(raw))
    # El oráculo externo no forma parte de la entrada del constructor.
    oracle = json.loads((profiles / 'acceptance-oracle.json').read_text())
    accepted = {}
    for artifact, target in oracle.items():
        original = reference / target['original']
        raw = original.read_bytes()
        if sha(original) != target['sha256'] or len(raw) != target['size']:
            raise ValueError('Referencia externa incorrecta')
        comparisons = []
        for attempt in ('one', 'two'):
            data = (work / attempt / (artifact + '.zip')).read_bytes()
            first = next((i for i, (a, b) in enumerate(zip(data, raw)) if a != b),
                         None if len(data) == len(raw) else min(len(data), len(raw)))
            comparisons.append(dict(equal=data == raw, first_difference=first))
        accepted[artifact] = dict(original=target, builds=results[artifact],
                                  comparisons=comparisons,
                                  profile_sha256=sha(profiles / (artifact + '.json')))
    # Controles de integración: rechazo antes de publicar salida.
    failures = []
    profile = json.loads((profiles / 'ART-003.json').read_text())
    builder = HERE / 'historical_builder.py'
    for name, field, value in [('wrong-blob', 'blob', '0' * 40),
                               ('wrong-sha', 'sha256', '0' * 64),
                               ('wrong-size', 'bytes', 1)]:
        candidate = json.loads(json.dumps(profile))
        candidate['entries'][0][field] = value
        path = work / (name + '.json')
        write(path, candidate)
        target = work / (name + '.zip')
        call = subprocess.run([sys.executable, '-B', str(builder),
             str(work / 'one/repo'), str(path), str(target)],
             capture_output=True, text=True, timeout=90)
        failures.append(dict(case=name, code=call.returncode,
                             error=call.stderr.strip(), published=target.exists()))
    existing = work / 'one/ART-003.zip'
    before = sha(existing)
    call = subprocess.run([sys.executable, '-B', str(builder),
        str(work / 'one/repo'), str(profiles / 'ART-003.json'), str(existing)],
        capture_output=True, text=True, timeout=90)
    failures.append(dict(case='existing-output', code=call.returncode,
                         error=call.stderr.strip(), unchanged=sha(existing) == before))
    report = dict(artifacts=accepted, negative_controls=failures,
                  profile_regeneration='byte identical', git_clones=2,
                  constructor_original_archive_input=False,
                  external_comparison_after_construction=True,
                  qualification='autonomous historical ZIP reconstruction only')
    write(output, report)
    if not all(c['equal'] for a in accepted.values() for c in a['comparisons']):
        raise ValueError('Diferencia histórica, consultar informe')
    if not all(c['code'] == 1 and not c.get('published', False)
               and c.get('unchanged', True) for c in failures):
        raise ValueError('Control negativo fallido')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'work', 'reference', 'output'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    run(args.repo.resolve(), args.work.resolve(), args.reference.resolve(),
        args.output.resolve())
