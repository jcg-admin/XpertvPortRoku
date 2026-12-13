"""Prepara fuente aislada para un arnés STA; no compila ni inicia red."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SOURCE = 'XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs'
OLD = b'new TcpListener(IPAddress.Any, DefaultPort)'
NEW = b'new TcpListener(IPAddress.Loopback, 0)'


def prepare(revision, dest):
    raw = subprocess.check_output(['git', '-C', str(ROOT), 'show', revision+':'+SOURCE])
    if raw.count(OLD) != 1:
        raise ValueError('Preimagen de listener no coincide')
    dest.mkdir(parents=True, exist_ok=False)
    adapted = raw.replace(OLD, NEW)
    (dest/'XuperTvBridge.cs').write_bytes(adapted)
    harness = (HERE/'NativeListenerProbe.cs').read_bytes()
    (dest/'NativeListenerProbe.cs').write_bytes(harness)
    return {'revision': revision, 'source': SOURCE,
            'source_sha256': hashlib.sha256(raw).hexdigest(),
            'adapted_sha256': hashlib.sha256(adapted).hexdigest(),
            'harness_sha256': hashlib.sha256(harness).hexdigest(),
            'substitution': [OLD.decode(), NEW.decode()],
            'runtime': 'Windows net48 STA; network namespace/host isolated; no Show/Load',
            'compile': 'pending', 'execution': 'pending'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('dest', type=Path)
    args = parser.parse_args()
    print(json.dumps(prepare(args.revision, args.dest), indent=2, sort_keys=True))
