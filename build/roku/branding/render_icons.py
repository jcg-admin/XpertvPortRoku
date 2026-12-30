"""Genera iconos Roku transparentes a partir de maestros SVG propios."""
import argparse
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def render(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for master in sorted((HERE / "icons").glob("*.svg")):
        size = 96 if master.stem == "lock" else 64
        subprocess.run(
            ["inkscape", str(master), "--export-area-page",
             f"--export-width={size}", f"--export-height={size}",
             f"--export-filename={destination / (master.stem + '.png')}"],
            check=True,
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--destination", type=Path, required=True)
    render(parser.parse_args().destination)
