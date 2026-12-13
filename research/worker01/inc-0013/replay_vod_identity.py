"""Reutiliza el arnes dirigido inc-0003 con la rutina local vigente."""
import argparse
import importlib.util
import json
import hashlib
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SPEC = importlib.util.spec_from_file_location('prior', HERE.parent / 'inc-0003/prepare_runtime.py')
PRIOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PRIOR)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('brs', type=Path)
    p.add_argument('result', type=Path)
    args = p.parse_args()
    source = (ROOT / PRIOR.VOD).read_bytes()
    program = (PRIOR.routine(source, 'RunVodDur') + '\n' +
               PRIOR.routine(source, 'VodPtsSeconds') + PRIOR.VOD_MOCK)
    with tempfile.TemporaryDirectory() as dest:
        target = Path(dest) / 'r04-candidate.brs'
        target.write_text(program)
        run = subprocess.run([str(args.brs), '--root', dest, str(target)],
                             cwd=dest, text=True, capture_output=True, timeout=30)
    rows = [int(line[1:]) for line in run.stdout.splitlines() if line.startswith('@')]
    expected = [90, 0, 0]
    result = dict(runtime='brs 0.45.0', source_sha256=hashlib.sha256(source).hexdigest(),
        program_sha256=hashlib.sha256(program.encode()).hexdigest(),
        oracle=expected, actual=rows, stdout=run.stdout, stderr=run.stderr,
        exit_code=run.returncode, pass_control=run.returncode==0 and not run.stderr and rows==expected,
        scope='RunVodDur and VodPtsSeconds actual; FetchVodRange and ExtractPtsFromTs boundary doubles; no native HTTP')
    args.result.write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))
    return int(not result['pass_control'])

if __name__ == '__main__': raise SystemExit(main())
