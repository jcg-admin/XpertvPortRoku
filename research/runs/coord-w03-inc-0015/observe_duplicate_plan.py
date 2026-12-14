"""Caracteriza claves repetidas en un receptor candidato aislado."""
import hashlib
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch


def observe(module):
    """Comprueba una recepción sintética; no usa adquisición ni instalación."""
    spec = importlib.util.spec_from_file_location('candidate', module)
    receiver = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(receiver)
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        raw = b'fixture'
        (root / 'a').write_bytes(raw)
        plan = {'required_unique': 1, 'entries': [{
            'file': 'a', 'lots': ['fixture'],
            'hashes': {'sha256': hashlib.sha256(raw).hexdigest()}}],
            'lots': {'fixture': {'files': ['a'], 'count': 1}}}
        ambiguous = json.dumps(plan).encode().replace(
            b'"required_unique": 1',
            b'"required_unique": 999, "required_unique": 1')
        source = root / 'plan.json'
        source.write_bytes(ambiguous)
        target = root / 'receipt.json'
        argv = ['acquire_x02.py', str(source), str(root), 'verify',
                'fixture', '--report', str(target)]
        with patch.object(sys, 'argv', argv):
            result = receiver.main()
        report = json.loads(target.read_bytes())
        assert result == 0 and report['verified'] == 1
        return {'fixture': ('synthetic duplicate top-level required_unique, '
                            'last value retained'), 'exit': result,
                'verified': report['verified'],
                'raw_plan': ambiguous.decode(), 'receipt': report,
                'limit': ('No authority granted; parser ambiguity on plan, '
                          'not authority document; verify only.')}


if __name__ == '__main__':
    print(json.dumps(observe(Path(sys.argv[1])), indent=2))
