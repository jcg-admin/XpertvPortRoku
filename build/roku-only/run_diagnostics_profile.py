"""Reconstruye y verifica el módulo nativo; nunca exporta un paquete."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import tempfile

from build_candidate import blob, stage_future, validate
from check_future_overlays import HERE, PROOF, apply_checked, hashes, stage_base

RECEIPT = "bee98e91baf69a7dcfc8f2db29858bf9ab9d5535"
PATCHES = (
    "future-item-error-overlay.patch",
    "future-episode-owner-overlay.patch",
    "future-native-diagnostics-overlay.patch",
    "future-playback-observer-overlay.patch",
)
ADDED = ("source/diagnostics.brs", "components/settings_diagnostics.brs")


def stage_diagnostics(stage):
    """Compone el perfil local desde el árbol admitido 0006, sin cambiarlo."""
    receipt = json.loads(blob(RECEIPT, PROOF.replace("0005/", "0006/")))
    inventory = set(receipt["files"])
    stage_base(stage, inventory)
    stage_future(stage, inventory)
    if hashes(stage, inventory) != receipt["files"]:
        raise ValueError("Unexpected Roku-only 0006 staging tree")
    for patch in PATCHES:
        apply_checked(stage, (HERE / patch).read_bytes(), inventory)
    for relative in ADDED:
        current = stage / relative
        if current.exists():
            raise ValueError(f"Unexpected existing profile member: {relative}")
        current.write_bytes((HERE / "diagnostics/runtime" / relative).read_bytes())
    inventory.update(ADDED)
    validate(stage, inventory)
    return hashes(stage, inventory)


def run(brs, bsc):
    """Valida fuentes reales y controla los oráculos y la compilación."""
    with tempfile.TemporaryDirectory(prefix="xpr-diagnostic-stage-") as tmp:
        stage = Path(tmp)
        file_hashes = stage_diagnostics(stage)
        compilation = subprocess.run(
            [str(bsc), "--no-project", "--create-package=false", "--copy-to-staging=false",
             "--deploy=false", "--diagnostic-level=warn", "--noColor"],
            cwd=stage, check=True, capture_output=True, text=True, timeout=45)
        if compilation.stderr or re.search(r"\b(?:warning|error) BS\d+", compilation.stdout, re.I):
            raise ValueError(f"Unexpected diagnostics: {compilation.stdout}\n{compilation.stderr}")
        observer = subprocess.run(
            ["python3", "-B", str(HERE / "run_playback_observer_probe.py"), tmp, str(brs)],
            check=True, capture_output=True, text=True, timeout=25)
        sandbox = stage / "probe"
        sandbox.mkdir()
        (sandbox / "manifest").write_text("title=Diagnostics model\nmajor_version=1\n")
        core = subprocess.run(
            [str(brs), "-r", str(sandbox), str(stage / ADDED[0]), str(stage / ADDED[1]),
             str(HERE.parent.parent / "tests/roku/check_value.brs"),
             str(HERE / "diagnostics/diagnostics_fixture.brs")],
            check=True, capture_output=True, text=True, timeout=20)
        expected = 14
        if (core.stderr or core.stdout.count("PASS {") != expected
                or core.stdout.splitlines()[-1:] != ["FAILURES= 0"]):
            raise ValueError(f"Unexpected core results: {core.stdout}\n{core.stderr}")
    return {"base_receipt": RECEIPT, "source_files": len(file_hashes),
            "source_manifest_sha256": sha256(json.dumps(file_hashes, sort_keys=True).encode()).hexdigest(),
            "compile": "PASS", "observer_cases": observer.stdout.count("PASS {"),
            "model_cases": expected, "physical": "NOT_RUN", "package_generated": False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("brs", type=Path)
    parser.add_argument("bsc", type=Path)
    args = parser.parse_args()
    print(json.dumps(run(args.brs.resolve(strict=True), args.bsc.resolve(strict=True)), indent=2))


if __name__ == "__main__":
    main()
