"""Reproduce las verificaciones de aceptación de tres entregas AS-IS."""
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
base = "172e43896b889b5833700216458be55353272f9f"
register = "doc/project-management/planning/backlog/execution-register.json"

def git(*args):
    return subprocess.check_output(["git", "-C", str(root), *args])

def data(path, rev=base):
    return git("show", f"{rev}:{path}")

def read(path, rev=base):
    return json.loads(data(path, rev))

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

reg = read(register)
dispatch = reg["dispatches"]["XPR-COORD-W02-ASIS-0002"]
contract_path = dispatch["contract_path"]
assert sha(data(contract_path)) == dispatch["contract_sha256"]
contract = read(contract_path)
results = {"source_commit": base, "dispatch": contract["id"],
           "contract_sha256": dispatch["contract_sha256"], "tasks": {}}
task_rows = []
for number in range(1, 4):
    key = f"XPR-TSK-ASIS-D0{number}-03"
    task = next(x for x in reg["tasks"] if x["id"] == key)
    original = next(x for x in contract["tasks"] if x["id"] == key)
    assert task["assignment"] == contract["assignment"] and task["dispatch"] == contract["id"]
    assert all(task[k] == original[k] for k in ("acceptance", "pbi_id", "write_scope", "dependencies", "prior_evidence_tasks"))
    assert task["observed_status"] == "awaiting_review" and not task["acceptance_granted"]
    folder = task["write_scope"][0]
    assert read(folder + "execution-state.json")["state"] == "awaiting_review"
    artifacts = task["state_evidence"]
    assert sha(data(artifacts["original_path"])) == artifacts["original_identity"]["sha256"]
    for record in artifacts["evidence"]:
        raw = data(record["path"])
        assert (len(raw), sha(raw)) == (record["size"], record["sha256"])
    for record in read(folder + "manifest.json")["entries"]:
        raw = data(record["path"])
        assert (len(raw), sha(raw)) == (record["bytes"], record["sha256"])
    proof = read(folder + "evidence.json")
    assert all(proof["gates"][k] == "verified_for_documentary_scope" for k in original["required_gates"])
    required = {}
    for path in original["evidence_refs"]:
        ref = next(x for x in proof["evidence"] if x["path"] == path)
        assert sha(data(path, ref["revision"])) == ref["sha256"]
        required[path] = ref["sha256"]
    docs = read(folder + "documentation-impact.json")["dispositions"]
    assert {x["path"]: x["preimage_sha256"] for x in docs} == {x["path"]: x["preimage_sha256"] for x in original["documentation_impact"]}
    applied = None
    for item in docs:
        preimage = data(item["path"], item["candidate_reference"])
        assert sha(preimage) == item["preimage_sha256"]
        if item["disposition"] != "PATCH_PROPOSED":
            assert item["disposition"] == "NO_CHANGE_JUSTIFIED" and item["reason"]
            continue
        patch = data(item["patch"])
        assert sha(patch) == item["patch_sha256"]
        lines = patch.decode().splitlines()
        idx = next(i for i, line in enumerate(lines) if line.startswith("@@"))
        start = int(re.match(r"@@ -(\d+)", lines[idx])[1]) - 1
        edits = [line for line in lines[idx + 1:] if line and line[0] in "+- "]
        before = [line[1:] for line in edits if line[0] != "+"]
        after = [line[1:] for line in edits if line[0] != "-"]
        pre = preimage.decode().splitlines()
        assert pre[start:start+len(before)] == before
        replay = "\n".join(pre[:start] + after + pre[start+len(before):]) + "\n"
        assert sha(replay.encode()) == item["postimage_sha256"]
        assert all(line[1:] in data(item["path"]).decode().splitlines() for line in edits if line.startswith("+"))
        applied = item["path"]
    assert applied
    row = {"scope": "documentary_deliverable", "original_criteria": original["acceptance"],
           "required_evidence_sha256": required, "documentation_preimages": len(docs),
           "patch_replays_and_text_preserved": applied, "historical_status": "awaiting_review",
           "promotion": False, "native_execution": False}
    results["tasks"][key] = row
    task_rows.append((folder, proof, row))

folder, proof, row = task_rows[0]
d = read(folder + "residual-priority-matrix.json")
e = {Path(x["path"]).name: x for x in proof["evidence"]}
assert d["population"] == read(e["method-reconciliation.json"]["path"])
dkeys = {tuple(r[k] for k in ("component", "token", "signature", "artifact_sha256", "cil_sha256", "level")) for r in d["population"]}
assert len(dkeys) == 164 and Counter(k[-1] for k in dkeys) == {5: 130, 6: 34}
expected = {(r["component"], r["token"]) for r in read(e["residual-methods.json"]["path"])
            if r["level"] == 5 and r["priority_unit"]}
priority = d["priority_contracts"]
assert len(priority) == len(expected) == 27 and not d["promotions"]
assert {(r["identity"]["component"], r["identity"]["token"]) for r in priority} == expected
assert all(r["hypothesis"] and r["harness"] and r["historical_preparation"]
           and r["promotion_condition"] and not r["promotion"] for r in priority)
harness = next(r["harness"] for r in priority if r["identity"]["token"] == "0600000b")
installer = e["XuperTvInstaller.cs"]
wanted = {r["bytes"]: r["sha256"] for r in (harness, installer)}
found = set()
for line in git("cat-file", "--batch-all-objects", "--batch-check=%(objectname) %(objecttype) %(objectsize)").decode().splitlines():
    oid, typ, size = line.split()
    size = int(size)
    if typ == "blob" and size in wanted and sha(git("cat-file", "blob", oid)) == wanted[size]:
        found.add(size)
custody = read(".agents/workspace/desktop-build-resource/runs/coord-desktop-inc-0017/xpr-worker-02-inc-0017-delta-manifest.json")
assert harness["sha256"] in json.dumps(custody)
row.update({"verdict": "qualification_open" if found != set(wanted) else "requires_scope_reassessment",
            "criteria_results": ["partial_exact_harness_not_attested", "awaiting_review_preserved_formal_impediment_required"],
            "identity_population": {"total":164, "L5":130, "L6":34, "priority":27, "promotions":0},
            "unresolved_exact_bytes": [r for r in (harness, installer) if r["bytes"] not in found],
            "custody_followup": {"parent": "/XPR-Private-Custody/worker-02/inc-0016/xpr-worker-02-inc-0016-private-recovery.bundle",
                "delta": "/XPR-Private-Custody/worker-02/inc-0017/xpr-worker-02-inc-0017-private-delta.bundle",
                "boundary": "Private verification only; excluded from published material by custody manifest. Reconcile Installer from documented worker parent or exact bytes, without claiming recovered genealogy."}})

folder, proof, row = task_rows[1]
d = read(folder + "sem-boundary-matrix.json")
assert {x["desktop"]["id"] for x in d["rows"]} == {f"D02-F0{i}" for i in range(1, 7)}
assert {x["roku"]["id"] for x in d["rows"]} == {f"BR-0{i}" for i in range(1, 7)}
assert len(d["rows"]) == 6 and set(d["dimensions"]) == {"SEM-01", "SEM-02", "SEM-04", "SEM-05"}
assert all(r["hypothesis"] and r["oracle"] and r["oracle_by_dimension"]
           and r["status"] == "proposal_not_executed" for r in d["rows"])
assert not d["executed"]
anchors = {"5ac93.brs":"b747458cf33731bba7d77dbbb3e68ad8f71035bb",
           "BridgeTask.brs":base, "XuperTvBridge.cs":"33648adc33f5792723d5ea441dcd17d1c825e78a"}
for ref in proof["evidence"]:
    name = Path(ref["path"]).name
    if name in anchors:
        assert sha(data(ref["path"], anchors[name])) == ref["sha256"]
    if name == "net-sem-reconciliation.json":
        assert sha(data(".agents/workspace/agent-engineering/runs/coord-as-is-continuation-0001/" + name)) == ref["sha256"]
row.update({"verdict": "eligible_for_bounded_documentary_acceptance",
            "criteria_results": ["met_documentary_six_pairs_four_dimensions", "met_awaiting_review_preserved"],
            "pairs": [[r["desktop"]["id"],r["roku"]["id"]] for r in d["rows"]],
            "equivalent_source_anchors_not_worker_genealogy": anchors,
            "reserved": ["no socket or SceneGraph execution", "no STOP or protocol change", "private auxiliary notes not used as acceptance evidence"]})

folder, proof, row = task_rows[2]
d = read(folder + "encoder-spike-design.json")
raw = data(d["source"]["path"], "33648adc33f5792723d5ea441dcd17d1c825e78a")
assert (len(raw),sha(raw)) == (d["source"]["bytes"],d["source"]["sha256"])
text = raw.decode()
assert 'new[] { "h264_qsv", "h264_nvenc", "h264_amf" }' in text
assert [r["detected"] for r in d["rows"]] == ["h264_qsv","h264_nvenc","h264_amf","libx264"]
assert [r["actual_c_v"] for r in d["rows"]] == ["h264_qsv","h264_nvenc","libx264","libx264"]
assert [r["expected_first_video_encoder"] for r in d["cases"]] == [r["actual_c_v"] for r in d["rows"]]
assert [r["detected"] for r in d["rows"] if r["actual_c_v"] != r["on_success_session_encoder"]] == ["h264_amf"]
assert 'encoder = enc' in text and '-c:v libx264' in text
assert d["state"] == "PREPARED_NOT_AUTHORIZED_NOT_EXECUTED"
row.update({"verdict": "eligible_for_bounded_documentary_acceptance",
            "criteria_results": ["met_four_static_branches_and_discriminating_oracle", "met_awaiting_review_preserved"],
            "equivalent_bridge_source_not_worker_genealogy": "33648adc33f5792723d5ea441dcd17d1c825e78a",
            "negative_control": "AMF response label versus libx264 actual -c:v",
            "reserved": ["spike not executed", "no hardware activation or audible media validation"]})
print(json.dumps(results, ensure_ascii=False, indent=2))
