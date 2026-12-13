"""Ejecutar admisión real y rechazos con archivos ZIP reales."""
import argparse
import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

import historical_admission as gate

HERE = Path(__file__).resolve().parent
PROFILES = HERE.parent / 'inc-0010' / 'profiles'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def replay(repo, work):
    work.mkdir(parents=True, exist_ok=False)
    git_only = work / 'repo'
    subprocess.run(['git', 'clone', '--no-local', '--no-checkout',
                    str(repo), str(git_only)], check=True, timeout=60)
    subprocess.run(['git', '-C', str(git_only), 'remote', 'remove', 'origin'],
                   check=True)
    assert sorted(p.name for p in git_only.iterdir()) == ['.git']
    accepted = {}
    for artifact in ('ART-003', 'ART-004'):
        output = work / (artifact + '.zip')
        raw = subprocess.check_output([sys.executable, '-B',
              str(HERE / 'historical_admission.py'), str(git_only), artifact,
              str(PROFILES / (artifact + '.json')), str(output)], timeout=150)
        accepted[artifact] = json.loads(raw)
        assert digest(output) == accepted[artifact]['sha256']
    altered = json.loads((PROFILES / 'ART-003.json').read_bytes())
    altered['entries'][0]['date_time'][-1] += 2
    changed_profile = work / 'altered.json'
    changed_profile.write_text(json.dumps(altered))
    alternative = work / 'valid-but-altered.zip'
    # Reproducir el candidato válido, no aceptarlo como histórico.
    construction = gate.construct(git_only, changed_profile, alternative)
    policy = gate.read_policy()['approved_profiles']['ART-003']
    assert alternative.stat().st_size == policy['expected_size']
    assert digest(alternative) != policy['expected_sha256']
    controls = []
    for name, artifact, profile in (
            ('altered_profile', 'ART-003', changed_profile),
            ('swapped_profile', 'ART-003', PROFILES / 'ART-004.json')):
        target = work / (name + '.zip')
        call = subprocess.run([sys.executable, '-B',
            str(HERE / 'historical_admission.py'), str(git_only), artifact,
            str(profile), str(target)], capture_output=True, text=True,
            timeout=150)
        assert call.returncode == 1 and not target.exists()
        controls.append({'case': name, 'code': call.returncode,
                         'published': False, 'error': call.stderr.strip()})
    # Inyectar una salida ZIP real diferente en la frontera de aceptación;
    # no sustituir el constructor productivo ni presentar esto como su falla.
    def substituted(repo, snapshot, staged):
        shutil.copyfile(alternative, staged)
        return accepted['ART-003']['construction']

    rejected = work / 'wrong-result.zip'
    with patch.object(gate, 'construct', side_effect=substituted):
        try:
            gate.admit(git_only, 'ART-003', PROFILES / 'ART-003.json', rejected)
        except ValueError as error:
            assert str(error) == 'SHA-256 histórico'
            controls.append({'case': 'structurally_valid_wrong_result',
                             'published': False, 'error': str(error),
                             'same_size': True, 'builder_stdout_claims_approved': True})
        else:
            raise AssertionError('Se admitió un candidato distinto')
    assert not rejected.exists()
    prior = work / 'ART-003.zip'
    before = digest(prior)
    call = subprocess.run([sys.executable, '-B',
        str(HERE / 'historical_admission.py'), str(git_only), 'ART-003',
        str(PROFILES / 'ART-003.json'), str(prior)], capture_output=True,
        text=True, timeout=150)
    assert call.returncode == 1 and digest(prior) == before
    controls.append({'case': 'existing_output', 'code': call.returncode,
                     'unchanged': True, 'error': call.stderr.strip()})
    assert not list(work.glob('.historical-*'))
    return {'approved': accepted, 'negative_controls': controls,
            'alternate_construction': construction,
            'staging_clean': True, 'git_only_checkout': True,
            'original_zip_input': False,
            'limits': 'local acceptance; no remote or canonical publication'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'work', 'report'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    result = replay(args.repo.resolve(), args.work.resolve())
    args.report.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')
