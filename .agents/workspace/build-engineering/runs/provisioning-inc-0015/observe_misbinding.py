"""Registra el recibo inconsistente del candidato previo, no del activo."""
import json
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

from test_receipt_identity import ac, digest


def observe():
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        raw = b'fixture'
        (root / 'a').write_bytes(raw)
        plan = {'required_unique': 1, 'entries': [
            {'file': 'a', 'lots': ['fixture'],
             'hashes': {'sha256': digest(raw)}}],
            'lots': {'fixture': {'files': ['a'], 'count': 1}}}
        before = json.dumps(plan).encode()
        source = root / 'plan.json'
        source.write_bytes(before)
        receipt = root / 'receipt.json'
        verify = ac.verify

        def probe(row, payload):
            result = verify(row, payload)
            plan['entries'][0]['hashes']['sha256'] = '0' * 64
            source.write_bytes(json.dumps(plan).encode())
            return result

        argv = ['acquire_x02.py', str(source), str(root), 'verify',
                'fixture', '--report', str(receipt)]
        with patch.object(ac, 'verify', side_effect=probe), \
                patch.object(sys, 'argv', argv):
            rc = ac.main()
        report = json.loads(receipt.read_bytes())
        data = {'exit': rc, 'parsed_sha256': digest(before),
                'later_sha256': digest(source.read_bytes()), 'receipt': report,
                'mismatch': report['plan_sha256'] != digest(before)}
        assert rc == 0 and data['mismatch'] and report['verified'] == 1
        return data


if __name__ == '__main__':
    print(json.dumps(observe(), indent=2))
