"""Coteja entregas AS-IS de Build sin consumir toolchain ni ejecutar artefactos."""
import ast
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import tomllib
from urllib.parse import urlparse

root = Path(sys.argv[1]).resolve()
head = "ffe20d5aecb298f1431833b6449f534980549509"

def git(*args):
    return subprocess.check_output(["git", "-C", str(root), *args])

def blob(path, rev=head):
    return git("show", f"{rev}:{path}")

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def read(path, rev=head):
    return json.loads(blob(path, rev))

def verify(ref, rev=None, path=None):
    result = blob(path or ref["path"], rev or ref["revision"])
    assert sha(result) == ref["sha256"], ref
    assert len(result) == ref.get("size_bytes", ref.get("bytes", len(result))), ref
    return result

register = read("doc/project-management/planning/backlog/execution-register.json")
report = {"review_base": head, "native_or_consumer_execution": False, "tasks": {}}
proofs = {}
for unit in ("Q01-02", "Q02-02"):
    key = f"XPR-TSK-ASIS-{unit}"
    task = next(t for t in register["tasks"] if t["id"] == key)
    dispatch = register["dispatches"][task["dispatch"]]
    authority = dispatch["contract_path"]
    assert sha(blob(authority)) == dispatch["contract_sha256"]
    source = read(authority)
    original = next(t for t in source["tasks"] if t["id"] == key)
    assert task["acceptance"] == original["acceptance"]
    assert task["write_scope"] == original["write_scope"]
    assert task["assignment"] == dispatch["assignment"]
    dependency = task["dependencies"]
    assert dependency == [key.removesuffix("02") + "01"]
    assert dependency == original["dependencies"] and not task["acceptance_granted"]
    folder = task["write_scope"][0]
    execution = read(folder + "execution-state.json")
    assert execution["state"] == task["observed_status"] == "awaiting_review"
    frozen = task["state_evidence"]
    verify({"path": frozen["original_path"], **frozen["original_identity"]}, head)
    for ref in frozen["evidence"]:
        verify(ref, head)
    for ref in read(folder + "manifest.json")["files"]:
        verify(ref, head, ref["path"] if ref["path"].startswith(".agents/") else folder + ref["path"])
    impact = read(folder + "documentation-impact.json")
    patches = []
    records = impact.get("destinations", impact.get("impacts"))
    assert records
    for record in records:
        target = record["path"]
        preimage = blob(target, record.get("candidate_revision", record.get("preimage_reference")))
        assert sha(preimage) == record["preimage_sha256"]
        if record.get("patch"):
            patch_path = record["patch"]
            patch = blob(patch_path if patch_path.startswith(".agents/") else folder + patch_path)
            assert sha(patch) == record["patch_sha256"]
            with tempfile.TemporaryDirectory(prefix="xpr-doc-quality-") as tmp:
                f = Path(tmp) / target
                f.parent.mkdir(parents=True)
                f.write_bytes(preimage)
                subprocess.run(["git", "apply", "--unidiff-zero", "-"], cwd=tmp, input=patch, check=True)
                assert sha(f.read_bytes()) == record["postimage_sha256"]
                subprocess.run(["git", "apply", "-R", "--unidiff-zero", "-"], cwd=tmp, input=patch, check=True)
                assert f.read_bytes() == preimage
            patches.append(target)
    row = {"contract_sha256": dispatch["contract_sha256"],
           "authority": authority, "readiness": "historical_scope_verified_subject_to_predecessor_acceptance",
           "criteria": [{"criterion": c, "status": "met_with_documentary_boundary"} for c in task["acceptance"]],
           "historical_state": "awaiting_review", "required_predecessor": dependency[0], "checksummed_evidence_files": len(frozen["evidence"])+1,
           "documentation_preimages": len(records), "patches_forward_and_reverse": patches,
           "evidence_locator": folder + "evidence.json", "evidence_sha256": sha(blob(folder + "evidence.json")),
           "disposition": "eligible_for_bounded_documentary_acceptance"}
    report["tasks"][key] = row
    proofs[unit] = (folder, row, read(folder + "evidence.json"))

def functions(raw):
    tree = ast.parse(raw)
    return {n.name: n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef)}

_, row, d = proofs["Q01-02"]
prior = d["candidate_inc0019"]
rev = prior["proposal"]["active_head"]
raw = blob("build/toolchain/offline_provision.py", rev)
active = functions(raw)
called = lambda node: {n.func.id for n in ast.walk(node)
                       if isinstance(n, ast.Call) and isinstance(n.func, ast.Name)}
main = active["main"]
direct = active["provision"]
check = next(x for x in main.body if isinstance(x, ast.If)
             and isinstance(x.test, ast.Attribute) and x.test.attr == "check_only")
assert "load_approval" in called(main) and "check_lot" in called(ast.Module(body=check.body, type_ignores=[]))
assert not {"verified_stage", "provision"} & called(ast.Module(body=check.body, type_ignores=[]))
assert {"verified_stage", "provision"} <= called(main)
assert {"check_host_approval", "admit_profile", "check_lot"} <= called(direct)
assert "verified_stage" not in called(direct)
assert "profile.json" in ast.get_source_segment(raw.decode(), direct)
assert {r["route"] for r in d["active_routes"]} == {"CLI","direct","check-only"}
assert len(prior["logs"]) == 11 and sum(r["declared_executions"] for r in prior["logs"]) == 127
assert d["CST01_CST07"]["state"] == "definition_not_located_in_verified_dispatch_or_prior_worker_evidence"
assert len(prior["unchanged_methods"]) == 6 and len(prior["changed_methods"]) == 2
for item in prior["cost"]:
    copies = {"direct": (1, 1), "cli": (2, 1), "check-only": (0, 0)}[item["route"]]
    assert (item["before_stages"],item["after_stages"]) == copies
    assert (item["before_logical_bytes"],item["after_logical_bytes"]) == tuple(item["fixture_bytes"] * n for n in copies)
log_hits = {}
expected = {r["sha256"]: r["path"] for r in prior["logs"]}
# Busca sólo nombres de bitácoras citados; no vuelve a ejecutar consumidores.
for item in git("ls-tree","-rz","--name-only",head,"--",".agents/workspace","research").decode().split("\0"):
    if Path(item).name not in {Path(n).name for n in expected.values()}:
        continue
    digest = sha(blob(item))
    if digest in expected:
        log_hits[expected[digest]] = item
row.update({"active_reference":rev, "active_consumer_sha256":sha(raw),
            "source_routes_static_verified":["CLI","API direct","check-only"],
            "historical_log_total_declared":127,"historical_logs_reattested":log_hits,
            "cst_state":d["CST01_CST07"]["state"],
            "finding":"Cotejo AST de tres consumidores exactos y consistencia interna de conteos y costos. No se reproduce equivalencia de instrumentación, RED/GREEN ni recursos físicos de la propuesta privada.",
            "disposition":"eligible_for_static_qualification_only_pending_exact_candidate_evidence",
            "boundary":"El activo, la propuesta, la autoridad X02 y la verificación de bytes son distintos. Sin equivalencia validada de inc-0019, se mantienen sus resultados como históricos declarados, además de CST01–07 no localizados."})
row["criteria"][0]["status"] = "partial_active_routes_verified_private_proposal_not_revalidated"
row["criteria"][1]["status"] = "met_for_frozen_products_independent_review"
_, row, d = proofs["Q02-02"]
expected_claims = d["current_source_comparison"]
assert len(expected_claims) == len({x["path"] for x in expected_claims}) == 79
for revision, key in [(d["historical"],"historical_sha256"), (d["active"],"active_sha256")]:
    for claim in expected_claims:
        assert sha(blob(claim["path"], revision)) == claim[key]
candidate_baseline_mismatches = [claim["path"] for claim in expected_claims
                                 if sha(blob(claim["path"], d["candidate_baseline"])) != claim["private_sha256"]]
assert len(candidate_baseline_mismatches) == 5
for anchor in d["build_anchors"]:
    raw = verify(anchor)
    node = functions(raw)[anchor["symbol"]]
    assert node.lineno == anchor["line"]
recovered = blob("build/recover.sh", d["active"])
assert sha(recovered) == d["build_recover_sha256"]
assert d["current_build"] == "not_executed" and "target outside AS-IS" in d["future_zip_only"]
row.update({"historical_revision":d["historical"],"active_revision":d["active"],"historical_and_active_locators":158,
            "build_anchors":len(d["build_anchors"]), "legacy_private_anchors_excluded":candidate_baseline_mismatches,
            "finding":"Histórico, constructor candidato y objetivo ZIP-only son tres fronteras documentadas. Cinco hashes privados no son los de la base declarada; las diferencias y la reserva de genealogía privada se conservan, sin usarlas para inferir reproducción.",
            "boundary":"Aceptación sólo del mapa histórico/candidato/futuro sobre fuentes exactas revalidadas. No permite ejecutar build u OTA ni retirar Bridge/Installer/FFmpeg. La identidad completa del padre privado continúa sin acreditar."})
print(json.dumps(report, ensure_ascii=False, indent=2))
