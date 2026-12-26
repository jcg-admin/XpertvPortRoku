"""Reconstruye 0006 y comprueba la corrección posterior sin crear ni instalar ZIP."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

from build_candidate import blob, stage_future, validate
from check_future_overlays import HERE, PROOF, apply_checked, hashes, run_probe, stage_base

RECEIPT = "bee98e91baf69a7dcfc8f2db29858bf9ab9d5535"
PATCH = "future-item-error-overlay.patch"
PROBE = "run_item_error_probe.py"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("brs", type=Path)
    parser.add_argument("bsc", type=Path)
    args = parser.parse_args()
    brs, bsc = (entry.resolve(strict=True) for entry in (args.brs, args.bsc))
    receipt = json.loads(blob(RECEIPT, PROOF.replace("0005/", "0006/")))
    inventory = set(receipt["files"])
    with tempfile.TemporaryDirectory(prefix="xpr-item-error-followup-") as temp:
        stage = Path(temp)
        stage_base(stage, inventory)
        stage_future(stage, inventory)
        if hashes(stage, inventory) != receipt["files"]:
            raise ValueError("Unexpected Roku-only 0006 staging tree")
        print(run_probe(PROBE, stage, brs, "red"))
        apply_checked(stage, (HERE / PATCH).read_bytes(), inventory)
        print(run_probe(PROBE, stage, brs, "green"))
        episode_probe = "run_episode_owner_probe.py"
        print(run_probe(episode_probe, stage, brs, "red"))
        apply_checked(stage, (HERE / "future-episode-owner-overlay.patch").read_bytes(), inventory)
        print(run_probe(episode_probe, stage, brs, "green"))
        print(run_probe(PROBE, stage, brs, "green"))
        validate(stage, inventory)
        result = subprocess.run(
            [str(bsc), "--no-project", "--create-package=false", "--copy-to-staging=false",
             "--deploy=false", "--diagnostic-level=warn", "--noColor"],
            cwd=stage, check=True, capture_output=True, text=True, timeout=45)
        if result.stderr or re.search(r"\b(?:warning|error) BS\d+", result.stdout, re.I):
            raise ValueError("Unexpected BrightScript diagnostics")
        print("BrighterScript: PASS; physical: NOT_RUN")


if __name__ == "__main__":
    main()
