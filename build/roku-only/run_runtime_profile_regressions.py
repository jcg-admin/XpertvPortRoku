"""Demuestra las regresiones del perfil productivo sin conectar a un equipo."""

import argparse
from pathlib import Path
import subprocess
import tempfile

from verify_product_identity_stage import stage_identity

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def run_probe(script, stage, brs, options=()):
    result = subprocess.run(
        ["python3", "-B", str(ROOT / script), str(stage), str(brs), *options],
        capture_output=True, text=True, timeout=30, check=True,
    )
    if result.stderr:
        raise ValueError(result.stderr)
    print(result.stdout, end="")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("brs", type=Path)
    brs = cli.parse_args().brs.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="xpr-runtime-stage-controls-") as folder:
        for expected in ("red", "green"):
            stage = Path(folder) / expected
            stage.mkdir()
            stage_identity(stage, include_fixes=(expected == "green"))
            run_probe("build/roku-only/run_video_terminal_probe.py", stage, brs, ("--expected", expected))
            if expected == "green":
                run_probe(".agents/tools/roku/run_revisit_probe.py", stage, brs)
                run_probe("build/roku-only/run_playback_observer_probe.py", stage, brs)


if __name__ == "__main__":
    main()
