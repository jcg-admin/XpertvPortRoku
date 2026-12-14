"""Ejecuta brs aislado y conserva stdout bruto de manera reversible."""
import base64
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    with tempfile.TemporaryDirectory(prefix='xpr-w01-') as root:
        result = subprocess.run([str(Path(sys.argv[1]).resolve()), '--root',
                                 root, str(HERE / 'boundary.brs')],
                                capture_output=True, timeout=30)
    (HERE / 'execution.raw.b64').write_bytes(
        base64.encodebytes(result.stdout))
    normalized = b'\n'.join(line.rstrip() for line in
                            result.stdout.splitlines()) + b'\n'
    (HERE / 'execution.log').write_bytes(normalized)
    (HERE / 'execution.err').write_bytes(result.stderr)
    (HERE / 'execution.exit').write_text(str(result.returncode) + '\n')
    result.check_returncode()


if __name__ == '__main__':
    main()
