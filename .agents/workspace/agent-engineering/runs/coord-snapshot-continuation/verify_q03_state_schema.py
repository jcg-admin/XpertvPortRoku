"""Verifica el estado congelado y rechaza confundir esquema y workflow."""
import hashlib
import json
import sys
from pathlib import Path
from jsonschema import Draft202012Validator


def main():
    root = Path(sys.argv[1]).resolve()
    schema_path = root / ".agents/schemas/execution-state.schema.json"
    task = next((root / ".agents/workspace").rglob("XPR-TSK-ASIS-Q03-07"))
    original = task / "execution-state.json"
    sha = lambda data: hashlib.sha256(data).hexdigest()
    schema = json.loads(schema_path.read_bytes())
    state = json.loads(original.read_bytes())
    validator = Draft202012Validator(schema)
    assert schema["$id"] == "urn:xpr:agents:execution-state:0.2.0"
    assert state["workflow_version"] == "0.1.0" and state["state"] == "awaiting_review"
    validator.validate(state)
    assert not validator.is_valid(dict(state, workflow_version="0.2.0"))
    entries = json.loads((task / "manifest.json").read_bytes())["files"]
    for entry in entries:
        source = (task / entry["path"]).read_bytes()
        assert len(source) == entry["size_bytes"] and sha(source) == entry["sha256"]
    review = json.loads((task / "code_quality_review.json").read_bytes())
    proposals = json.loads((task / "manifest_locator_proposal.json").read_bytes())
    assert review["review"].startswith("partial") and not review["normalizations"]
    assert proposals["active_proposals"] == [] and not proposals["activation_authorized"]
    print(json.dumps({
        "state_sha256": sha(original.read_bytes()),
        "schema_sha256": sha(schema_path.read_bytes()),
        "original_valid": True,
        "invalid_workflow_mutation_rejected": True,
        "manifest_files_verified": len(entries),
        "projection_needed": False,
        "quality_review": review["review"],
        "acceptance_claimed": False,
    }, indent=2))


if __name__ == "__main__":
    main()
