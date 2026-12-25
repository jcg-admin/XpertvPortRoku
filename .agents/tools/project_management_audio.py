"""Concilia DOC-POSTIMAGE sin modificar el control general de BLD07."""

import subprocess

import project_management_reconciliation as audit
import workspace

CONTROL = "doc/project-management/planning/quality/audio-postimage.json"


def verify(root, record):
    """Comprueba preimagen, traslado, ancla y todos los cambios posteriores."""
    source, target = record["source"], record["target"]
    rule = audit.read(root, workspace.EVOLUTION_POLICY)["document_relocations"][source]
    if rule["target"] != target or (root / source).exists() or (root / source).is_symlink():
        raise ValueError("Document relocation path differs")
    original = workspace.blob_bytes(root, rule["source_revision"], source)
    if workspace.identity(original) != rule["source"]:
        raise ValueError("Document relocation preimage differs")
    rename = audit.git(root, "show", "--format=", "--name-status", "-M",
                       record["rename"], "--", source, target).decode().split()
    if len(rename) != 3 or not rename[0].startswith("R") or rename[1:] != [source, target]:
        raise ValueError("Recorded Git rename not found")
    if workspace.identity(workspace.blob_bytes(root, record["anchor"], target)) != rule["active"]:
        raise ValueError("Document frozen postimage differs")
    revisions = audit.git(root, "log", "--full-history", "--reverse", "--format=%H",
                          f"{record['anchor']}..HEAD", "--", target).decode().splitlines()
    if revisions != [item["commit"] for item in record["later"]]:
        raise ValueError("Unadjudicated document revision after the frozen postimage")
    for item in record["later"]:
        if workspace.identity(workspace.blob_bytes(root, item["commit"], target)) != item["identity"]:
            raise ValueError("Postimage lineage identity differs")
    path = root / target
    if path.is_symlink() or path.read_bytes() != workspace.blob_bytes(root, "HEAD", target):
        raise ValueError("Document worktree differs from its Git lineage")
    state = subprocess.run(["git", "-C", str(root), "merge-base", "--is-ancestor",
                            record["rename"], record["anchor"]], check=False, capture_output=True)
    if state.returncode:
        raise ValueError("Recorded rename is not an ancestor of frozen postimage")
    return {
        "disposition": "verified_documentary_evolution",
        "preimage": rule["source"], "frozen_postimage": rule["active"],
        "observed": record["later"][-1]["identity"], "postimage_edits": len(revisions),
        "bld07_change": False,
    }
