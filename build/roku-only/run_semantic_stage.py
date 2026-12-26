"""Verifica equivalencia de la migración en fuentes, sin producir candidatos."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

from build_candidate import validate
from run_diagnostics_profile import stage_diagnostics
from verify_semantic_routes import TASK_MOVES, load_tree, migrated, verify

HERE = Path(__file__).resolve().parent


def compare(stage, target, brs, path, args=(), legacy=()):
    """Exige las mismas salidas en el árbol previo y migrado."""
    def run(root, extra):
        cmd = ["python3", "-B", str(HERE / path), str(root), str(brs), *extra]
        result = subprocess.run(cmd, text=True, capture_output=True, check=True, timeout=35)
        if result.stderr:
            raise ValueError(f"Unexpected {path} diagnostics: {result.stderr}")
        return result.stdout

    before, after = run(stage, [*args, *legacy]), run(target, args)
    if before != after:
        raise ValueError(f"Rename changed results: {path}")
    return after.splitlines()[-1]


def verify_stage(brs, bsc):
    """Recompone y verifica sólo archivos productivos y referencias."""
    with tempfile.TemporaryDirectory(prefix="xpr-semantic-stage-") as folder:
        stage, target = (Path(folder) / name for name in ("before", "after"))
        stage.mkdir()
        stage_diagnostics(stage)
        unmodified = load_tree(stage)
        moved = migrated(unmodified, TASK_MOVES)
        for name, data in moved.items():
            path = target / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        verify(unmodified, load_tree(target))
        validate(target, set(moved))
        result = subprocess.run(
            [str(bsc), "--no-project", "--create-package=false", "--copy-to-staging=false",
             "--deploy=false", "--diagnostic-level=warn", "--noColor"],
            cwd=target, text=True, capture_output=True, check=True, timeout=45)
        if result.stderr or re.search(r"\b(?:warning|error) BS\d+", result.stdout, re.I):
            raise ValueError(f"Unexpected compilation output: {result.stdout}\n{result.stderr}")
        direct = compare(stage, target, brs, "run_semantic_task_probes.py", legacy=(
            "--subtitle", "components/Tasks/8f036.brs",
            "--vod-probe", "components/Tasks/7be14.brs",
        ))
        routes = compare(stage, target, brs, "hls/run_live_vod.py")
        origins = compare(stage, target, brs, "hls/run_vod_origin_response.py", ("--expected", "green"))
    return {"preimage_files": len(unmodified), "renamed_files": len(TASK_MOVES),
            "inventory": len(moved), "compile": "PASS", "package_generated": False,
            "physical": "NOT_RUN", "task_probe_transcript": direct,
            "live_vod_transcript": routes, "vod_origin_transcript": origins}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("brs", type=Path)
    parser.add_argument("bsc", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify_stage(args.brs.resolve(strict=True), args.bsc.resolve(strict=True)),
                     indent=2))


if __name__ == "__main__":
    main()
