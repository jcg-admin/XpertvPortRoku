"""Medir el Channel.zip experimental del árbol integrado, sin compilar PE."""
import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'inc-0009'))
from package_characterize import stage_and_pack

REVISION = '74992ee0e19e53abe13d359ea3be6316f422666b'


def describe(path):
    raw = path.read_bytes()
    return {'sha256': hashlib.sha256(raw).hexdigest(), 'bytes': len(raw)}


def measure(repo, work):
    head = subprocess.check_output(['git', '-C', str(repo), 'rev-parse', 'HEAD']).decode().strip()
    assert head == REVISION
    assert not subprocess.check_output(['git', '-C', str(repo), 'status', '--porcelain'])
    work.mkdir(parents=True, exist_ok=False)
    data = stage_and_pack(repo, work, REVISION)
    profile = json.loads((repo / 'build/profile.json').read_bytes())
    contract = repo / 'research/runs/coord-0016/resource-build-contract.json'
    c = json.loads(contract.read_bytes())
    assert c['id'] == 'XPR-BLD-RESOURCE-0001'
    return {'contract': c['id'], 'contract_version': c['version'],
            'contract_identity': describe(contract), 'revision': head,
            'channel_profile': describe(repo / 'build/profile.json'),
            'channel_version': profile['version'], 'channel_kind': profile['channel'],
            'candidate': describe(work / 'Channel.zip'),
            'entries': len(data['package']['entries']),
            'installer_profiles': sorted(profile['profiles']),
            'logical_resource_name': c['logical_name'],
            'required_flags': 1, 'required_implementation': 0,
            'bridge_expected_channel_resource_count': 0,
            'stage_function_sha256': data['stage_function_sha256'],
            'excluded': data['excluded'], 'static_checks': data['static_checks'],
            'disposition': 'measured experimental candidate; independent authorization pending; no PE built',
            'not_universal_identity': True, 'bsc': 'not executed'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'work', 'report'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    result = measure(args.repo.resolve(), args.work.resolve())
    args.report.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')
