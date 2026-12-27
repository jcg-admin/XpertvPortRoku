"""Reconstruye, normaliza y compila fuentes sin producir paquetes ni desplegar."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys
import tempfile

from product_identity import NOTICE, NORMALIZED_SOURCES, PRODUCT, VERSION_SCRIPT, fields
from product_identity import identity, normalize_source, verify
from component_names import FILES, project
from build_candidate import blob, git
from run_diagnostics_profile import stage_diagnostics
from check_future_overlays import apply_checked
from verify_semantic_routes import TASK_MOVES, check_references, load_tree, migrated

HERE = Path(__file__).resolve().parent
FULL_MOVES = json.loads((HERE / "semantic/runtime_source_moves.json").read_bytes())
FINAL_MOVES = {old: new for old, new in FULL_MOVES.items() if old not in TASK_MOVES}


def rename_remaining(files, profile=False):
    """Mantiene la etapa histórica; renombra sólo tras aplicar sus transformaciones."""
    aliases = dict(FINAL_MOVES)
    if profile and "components/03fa1.brs" not in files:
        aliases.pop("components/03fa1.brs")  # Ausente por el perfil histórico Roku-only.
    return migrated(files, aliases)

ADDITIONS = (VERSION_SCRIPT, NOTICE, "components/AppIdentityLabel.xml", "components/app_identity_label.brs")


def addition(name):
    revision = "454655aeee938eecaeaed1e96145414e6f77a545"
    data = blob(revision, "xupertv-roku/" + FILES.get(name, name))
    if name == "components/AppIdentityLabel.xml":
        data = data.replace(b"pkg:/components/AppIdentityLabel.brs", b"pkg:/components/app_identity_label.brs")
    return data



def stage_identity(stage, include_fixes=True):
    """Aplica la identidad sobre un árbol reclasificado sin alterar el original."""
    with tempfile.TemporaryDirectory(prefix="xpr-product-identity-input-") as directory:
        base = Path(directory)
        stage_diagnostics(base)
        if include_fixes:
            apply_checked(base, (HERE / "future-video-terminal-overlay.patch").read_bytes(),
                          set(load_tree(base)))
        original = migrated(load_tree(base), TASK_MOVES)
    expected = {
        name: normalize_source(name, data.decode()).encode()
        if name in NORMALIZED_SOURCES else data
        for name, data in original.items()
    }
    expected.update({name: addition(name) for name in ADDITIONS})
    renamed = project(rename_remaining(expected, profile=True))
    for name, data in renamed.items():
        path = stage / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    verify(stage)
    active = load_tree(stage)
    check_references(active)
    if any(Path(name).suffix in {".py", ".mjs", ".ts", ".js"} for name in active):
        raise ValueError("Engineering scripts must not enter the Roku runtime inventory")
    if active != renamed:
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
    proof_path = (HERE.parents[1] / ".agents/workspace/product-characterization/runs/"
                  "coord-roku-naming-contract/receipt.json")
    authority = None
    current = load_tree(PRODUCT)
    if proof_path.is_file():
        receipt = json.loads(proof_path.read_bytes())
        authority = "454655aeee938eecaeaed1e96145414e6f77a545"
        successor = receipt["source_revision"]
        ui_proof = (proof_path.parent.parent / "coord-roku-scenegraph-ui/receipt.json")
        if ui_proof.is_file():
            ui_revision = json.loads(ui_proof.read_bytes())["source_revision"]
            git("merge-base", "--is-ancestor", successor, ui_revision)
            successor = ui_revision
        strict_proof = proof_path.parent.parent / "coord-roku-strict-tdd/receipt.json"
        if strict_proof.is_file():
            sys.path.insert(0, str(HERE.parents[1] / ".agents/tools"))
            from project_management_runtime_moves import verified_source_revision

            successor = verified_source_revision(HERE.parents[1])
        git("merge-base", "--is-ancestor", authority, successor)
        git("merge-base", "--is-ancestor", successor, "HEAD")

        def tree_at(commit):
            entries = git("ls-tree", "-r", "--name-only", "-z", commit, "--", prefix).decode()
            return {entry.removeprefix(prefix): blob(commit, entry)
                    for entry in entries.split("\0") if entry}

        if current != tree_at(successor):
            raise ValueError("Current source differs from the integrated naming receipt")
        current = tree_at(authority)
    changed = {}
    identity = {}
    for name, data in before.items():
        expected = normalize_source(name, data.decode()).encode() if name in NORMALIZED_SOURCES else data
        identity[name] = expected
        if name in NORMALIZED_SOURCES:
            changed[name] = {"before": sha256(data).hexdigest(), "after": sha256(expected).hexdigest()}
    identity.update({name: addition(name) for name in ADDITIONS})
    if current != project(rename_remaining(identity)):
        raise ValueError("Unrelated change in canonical root")
    result = {"revision": revision, "moved_files": len(before),
              "identity_sources": changed, "added": sorted(ADDITIONS)}
    if authority is not None:
        result["identity_only_revision"] = authority
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--toolchain", required=True, type=Path)
    args = parser.parse_args()
    verify(PRODUCT)
    checkout = verify_checkout()
    toolchain = args.toolchain.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="xpr-product-identity-stage-") as directory:
        stage = Path(directory)
        original, active = stage_identity(stage)
        result = subprocess.run(
            ["node", str(Path(__file__).resolve().parents[1] / "roku/compile_sources.mjs"),
             "--source", str(stage), "--toolchain", str(toolchain)],
            check=True, capture_output=True, text=True, timeout=150)
        compiler = json.loads(result.stdout)
        if (result.stderr or compiler["compile"] != "PASS" or compiler["package_generated"]
                or compiler["deploy"] or compiler["staging_written"]):
            raise ValueError("Node compiler control did not verify the source-only profile")
    print(json.dumps({
        "version": identity(), "baseline_members": len(original), "normalized_members": len(active),
        "manifest_sha256": sha256(active["manifest"]).hexdigest(),
        "notice_sha256": sha256(active[NOTICE]).hexdigest(), "compile": "PASS",
        "physical": "NOT_RUN", "package_generated": False, "checkout": checkout,
        "compiler_control": compiler,
    }, indent=2))


if __name__ == "__main__":
    main()
