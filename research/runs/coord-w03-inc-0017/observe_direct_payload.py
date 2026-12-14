"""Caracteriza el aprovisionamiento directo con datos sintéticos y dobles."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

sys.path.insert(0, str(Path(sys.argv[1]).resolve() / 'build/toolchain'))
import offline_provision as provision


def digest(data):
    return hashlib.sha256(data).hexdigest()


def observe(mutate):
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        plan = root / 'inventory.json'
        payload = root / 'payload'
        relative = 'binary/plantuml-1.2025.4.jar'
        source = payload / relative
        source.parent.mkdir(parents=True)
        original = b'synthetic original; never executable'
        changed = b'synthetic modified; never executable'
        source.write_bytes(original)
        row = {'file': relative, 'lots': ['plantuml'],
               'hashes': {'sha256': digest(original)}}
        document = {'required_unique': 1, 'entries': [row],
                    'lots': {'plantuml': {'count': 1, 'files': [relative]}}}
        raw = json.dumps(document).encode()
        plan.write_bytes(raw)
        approval = {'plan_sha256': digest(raw), 'entries': {relative: {
            'sha256': digest(original),
            'disposition': 'approved_for_internal_use',
            'license': 'synthetic', 'notice_reference': 'synthetic'}}}
        dest = root / 'destination'

        def after_verification(*args):
            # Barrera artificial posterior a check_lot; no carrera real.
            if mutate:
                source.write_bytes(changed)

        with patch.object(provision, 'PLAN', plan), \
                patch.object(provision, 'check_host_approval', return_value={}), \
                patch.object(provision, 'admit_profile', side_effect=after_verification), \
                patch.object(provision.os, 'uname', return_value=type('U', (), {
                    'sysname': 'Linux', 'machine': 'x86_64'})()), \
                patch.object(provision.platform, 'libc_ver', return_value=('glibc', '2.41')), \
                patch.object(provision, 'run') as runner, \
                contextlib.redirect_stdout(io.StringIO()):
            provision.provision('plantuml', payload, approval, dest)
            output = dest / 'plantuml-1.2025.4.jar'
            return dict(mutation_injected=mutate, expected_sha256=digest(original),
                        copied_sha256=digest(output.read_bytes()),
                        equal_to_verified=output.read_bytes() == original,
                        inventory_unchanged=plan.read_bytes() == raw,
                        mocked_calls=runner.call_count,
                        destination_created=dest.exists(),
                        real_tool_execution=False,
                        real_authority=False)


if __name__ == '__main__':
    stable, mutated = observe(False), observe(True)
    assert stable['equal_to_verified'] and not mutated['equal_to_verified']
    assert mutated['inventory_unchanged'] and mutated['mocked_calls'] == 3
    print(json.dumps({'scope': 'isolated synthetic direct API, host and runner mocked',
                      'stable': stable, 'mutated': mutated}, indent=2))
