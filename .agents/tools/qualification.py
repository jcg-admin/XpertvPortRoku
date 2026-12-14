"""Verifica los dos perfiles y aplica los contratos a los bytes regenerados."""
import argparse
from pathlib import Path
import subprocess
import sys

from channel_contracts import ROOT, run

REV = "8d59c27ed385af220010ad872e6efe502d9154a1"


def check(folder, profile):
    identity = REV + "-" + profile
    expected = ROOT / "build/manifests" / identity / "checksums.sha256"
    if (folder / "checksums.sha256").read_bytes() != expected.read_bytes():
        raise ValueError(identity)
    subprocess.run(["sha256sum", "--quiet", "-c", str(expected)], cwd=folder, check=True)
    run(folder, identity)
    out = subprocess.check_output([sys.executable, "-B", ".agents/tools/installer_contracts.py",
                                   "--identity", identity, "--candidate", folder.resolve()],
                                  cwd=ROOT, text=True, timeout=90)
    if out.count("ok=True") != 39 or not out.strip().endswith("Fallos 0"):
        raise ValueError("Contrato del instalador")
    print("39 contratos de instalador con recurso comprobado")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=["optimized","diagnostic"], required=True)
    parser.add_argument("--folder", type=Path)
    args = parser.parse_args()
    check(args.folder or ROOT / "dist/experimental" / (REV + "-" + args.profile), args.profile)
