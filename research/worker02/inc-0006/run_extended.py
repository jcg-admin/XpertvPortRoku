"""Reutiliza el ejecutor anterior con la extensión léxica, sin X01 activo."""
import argparse
from pathlib import Path
import sys
from extend_directed import generate

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent/'inc-0003'))
import run_directed

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--corpus', type=Path, required=True)
    args = parser.parse_args()
    run_directed.generate = lambda out: generate(out, args.corpus)
    args.fixture_only = False
    raise SystemExit(run_directed.run(args))
