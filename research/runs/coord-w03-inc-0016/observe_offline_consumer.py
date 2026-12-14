"""Contrasta dos interpretaciones del mismo inventario sintético."""
import contextlib
import hashlib
import io
import json
import pathlib
import sys
import tempfile
from unittest.mock import patch

sys.path.insert(0, sys.argv[1])
import acquire_x02 as receiver
import offline_provision as offline


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def main():
    with tempfile.TemporaryDirectory() as directory:
        root = pathlib.Path(directory)
        payload = root / 'payload'
        payload.mkdir()
        data = b'fixture'
        (payload / 'a').write_bytes(data)
        plan = {'required_unique': 1, 'entries': [
            {'file': 'a', 'lots': ['fixture'], 'hashes': {'sha256': sha(data)}}],
            'lots': {'fixture': {'files': ['a'], 'count': 1}}}
        raw = b'{"required_unique":999,' + json.dumps(plan).encode()[1:]
        source = root / 'plan.json'
        source.write_bytes(raw)
        approval = {'plan_sha256': sha(raw), 'entries': {'a': {
            'sha256': sha(data), 'disposition': 'approved_for_internal_use',
            'license': 'synthetic', 'notice_reference': 'synthetic'}}}
        auth = root / 'approval.json'
        auth.write_text(json.dumps(approval))
        try:
            receiver.parse_inventory(raw)
        except ValueError as error:
            strict = str(error)
        else:
            raise AssertionError('El receptor debe rechazar duplicados')
        stdout = io.StringIO()
        with patch.object(offline, 'PLAN', source), patch.object(sys, 'argv', [
                'offline', 'fixture', str(payload), str(auth),
                str(root / 'unused'), '--check-only', '--approval-sha256',
                sha(auth.read_bytes())]), contextlib.redirect_stdout(stdout):
            offline.main()
        assert not (root / 'unused').exists()
        result = {'scope': 'synthetic exact hash, check-only; no real authority',
                  'plan_sha256': sha(raw), 'strict_receiver': strict,
                  'offline_check_only': stdout.getvalue().strip(),
                  'destination_created': False,
                  'actual_installation': False}
        print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
