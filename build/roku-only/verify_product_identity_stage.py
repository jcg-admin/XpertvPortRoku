"""Reconstruye, normaliza y compila fuentes sin producir paquetes ni desplegar."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import tempfile

from product_identity import NOTICE, NORMALIZED_SOURCES, PRODUCT, VERSION_SCRIPT, fields
from product_identity import identity, normalize_source, stamp, verify
from build_candidate import blob, git
from run_diagnostics_profile import stage_diagnostics
from verify_semantic_routes import TASK_MOVES, check_references, load_tree, migrated

ADDITIONS = (VERSION_SCRIPT, NOTICE, "components/AppIdentityLabel.xml", "components/app_identity_label.brs")

def stage_identity(stage):
    """Aplica la identidad sobre un árbol reclasificado sin alterar el original."""
    with tempfile.TemporaryDirectory(prefix="xpr-product-identity-input-") as directory:
        base = Path(directory)
        stage_diagnostics(base)
        original = migrated(load_tree(base), TASK_MOVES)
    for name, data in original.items():
        path = stage / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    for name in ADDITIONS:
        (stage / name).write_bytes((PRODUCT / name).read_bytes())
    stamp(stage)
    verify(stage)
    active = load_tree(stage)
    check_references(active)
    expected = {
        name: normalize_source(name, data.decode()).encode()
        if name in NORMALIZED_SOURCES else data
        for name, data in original.items()
    }
    expected.update({name: (PRODUCT / name).read_bytes() for name in ADDITIONS})
    if active != expected:
        raise ValueError("Unrelated change in runtime identity staging")
    old = fields(original["manifest"].decode())
    new = fields(active["manifest"].decode())
    ignored = {*identity(), "subtitle", "copyright"}
    if {k: v for k, v in old.items() if k not in ignored} != {
        k: v for k, v in new.items() if k not in ignored
    }:
        raise ValueError("Technical manifest identity changed")
    return original, active


def verify_checkout():
    """Coteja todos los bytes actuales contra el commit de movimiento puro."""
    revision = "af91fc30203e163a63917184abdee2f9275f9fd2"
    prefix = "xupertv-roku/"
    names = git("ls-tree", "-r", "--name-only", "-z", revision, "--", prefix).decode()
    before = {path.removeprefix(prefix): blob(revision, path)
              for path in names.split("\0") if path}
    current = load_tree(PRODUCT)
    if set(current) != {*before, *ADDITIONS}:
        raise ValueError("Unexpected source membership after identity normalization")
    changed = {}
    for name, data in before.items():
        expected = normalize_source(name, data.decode()).encode() if name in NORMALIZED_SOURCES else data
        if current[name] != expected:
            raise ValueError(f"Unrelated change in canonical root: {name}")
        if name in NORMALIZED_SOURCES:
            changed[name] = {"before": sha256(data).hexdigest(), "after": sha256(expected).hexdigest()}
    return {"revision": revision, "moved_files": len(before),
            "identity_sources": changed, "added": sorted(ADDITIONS)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bsc", type=Path)
    args = parser.parse_args()
    verify(PRODUCT)
    checkout = verify_checkout()
    compiler = args.bsc.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="xpr-product-identity-stage-") as directory:
        stage = Path(directory)
        original, active = stage_identity(stage)
        result = subprocess.run(
            [str(compiler), "--no-project", "--create-package=false", "--copy-to-staging=false",
             "--deploy=false", "--diagnostic-level=warn", "--noColor"],
            cwd=stage, check=True, capture_output=True, text=True, timeout=45)
        if result.stderr or re.search(r"\b(?:warning|error) BS\d+", result.stdout, re.I):
            raise ValueError(f"Unexpected compilation output: {result.stdout}\n{result.stderr}")
    print(json.dumps({
        "version": identity(), "baseline_members": len(original), "normalized_members": len(active),
        "manifest_sha256": sha256(active["manifest"]).hexdigest(),
        "notice_sha256": sha256(active[NOTICE]).hexdigest(), "compile": "PASS",
        "physical": "NOT_RUN", "package_generated": False, "checkout": checkout,
    }, indent=2))


if __name__ == "__main__":
    main()
