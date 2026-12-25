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
for unit in ("Q01-01", "Q02-01", "Q02-03"):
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
    assert not task["dependencies"] and not task["acceptance_granted"]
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
           "authority": authority, "readiness": "historical_scope_verified_no_operational_dependencies",
           "criteria": [{"criterion": c, "status": "met_with_documentary_boundary"} for c in task["acceptance"]],
           "historical_state": "awaiting_review", "checksummed_evidence_files": len(frozen["evidence"])+1,
           "documentation_preimages": len(records), "patches_forward_and_reverse": patches,
           "evidence_locator": folder + "evidence.json", "evidence_sha256": sha(blob(folder + "evidence.json")),
           "disposition": "eligible_for_bounded_documentary_acceptance"}
    report["tasks"][key] = row
    proofs[unit] = (folder, row, read(folder + "evidence.json"))

_, row, data = proofs["Q01-01"]
inventory = data["inventory"]
index = json.loads(verify(inventory))
verify(inventory, data["revision"])
required = {e["file"]:e for e in index["entries"] if e["required"]}
assert len(required) == sum(e["required"] for e in index["entries"]) == 287
assert len(index["lots"]) == 8
for lot, details in index["lots"].items():
    assert set(details["files"]) == {path for path,e in required.items() if lot in e["lots"]}
lock = data["lock"]
format_lock = tomllib.loads(verify(lock, head).decode())
lookup = {(p["name"], p.get("version"), Path(urlparse(w["url"]).path).name):
          (w.get("size"), w["hash"]) for p in format_lock["package"] for w in p.get("wheels", ())}
records = lock["wheels_verified"]
assert len(records) == len({r["file"] for r in records}) == 35
for r in records:
    assert lookup[r["package"], r["version"], Path(r["file"]).name] == (r["size"], "sha256:" + r["sha256"])
    assert required[r["file"]]["hashes"]["sha256"] == r["sha256"]
source_functions = {}
for ref in data["route_trace"]:
    raw = verify(ref)
    assert verify(ref, data["revision"]) == raw
    tree = ast.parse(raw)
    functions = {n.name:n for n in ast.walk(tree) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))}
    assert functions[ref["symbol"]].lineno == ref["line"]
    source_functions[ref["symbol"]] = ast.get_source_segment(raw.decode(), functions[ref["symbol"]])
assert "approved_for_internal_use" in source_functions["check_lot"]
assert "notice_reference" in source_functions["check_lot"]
assert "sha256" in source_functions["load_approval"]
receipt = data["historical_receipt"]
assert receipt["historical_verified"] == 250 and receipt["missing"] == 37
assert len(receipt["notice_pending_records"]) == 6 and receipt["new_originals"] == 0
basis_path = ".agents/workspace/build-engineering/runs/provisioning-inc-0016/acquisition-qualification-disposition.json"
verify(receipt["basis"], head, basis_path)
row.update({"finding": "287 identidades declaradas en ocho lotes, 35 ruedas del lock y 17 localizadores AST contrastados. CLI exige digest externo; API directa no acredita autoridad. 250/287 recepciones históricas, 37 y seis avisos pendientes.",
            "boundary": "Trazabilidad documental únicamente. No se adquirió, instaló, activó o redistribuyó. Biblioteca X02 y autoridad de ejecución permanecen abiertas.", "inventory_sha256":inventory["sha256"], "lock_sha256":lock["sha256"], "oracles_verified": [287, 8, 35, 17],
            "private_revision_boundary": "El lock y la disposición de recepción se probaron por igualdad SHA de bytes, no por resurrección de 3b138c2."})

_, row, data = proofs["Q02-01"]
historical = data["historical_revision"]
assert git("rev-parse", historical + "^{tree}").decode().strip() == data["historical_tree"]
profile_links = {}
for profile in data["profiles"]:
    name = profile["configuration"]
    refs = {Path(ref["path"]).name:ref for ref in profile["documents"]}
    assert set(refs) == {"build-manifest.json", "checksums.sha256", "sbom.cdx.json", "validation-report.json"}
    documents = {key:verify(ref) for key, ref in refs.items()}
    manifest = json.loads(documents["build-manifest.json"])
    assert (manifest["revision"], manifest["tree"], manifest["configuration"]) == (historical, data["historical_tree"], name)
    source_rows = {r["path"]:{k:r[k] for k in ("bytes","sha256")} for r in profile["sources_verified"]}
    assert len(source_rows) == 79 and source_rows == manifest["sources"]
    for path, props in source_rows.items():
        verify({"path":path, **props}, historical)
    checksum = {name.removeprefix("*"):digest for digest,name in (line.split() for line in documents["checksums.sha256"].decode().splitlines())}
    artifacts = {r["name"]:{k:r[k] for k in ("bytes","sha256")} for r in profile["artifact_records"]}
    assert len(artifacts) == 5 and artifacts == manifest["artifacts"]
    assert all(checksum[n] == a["sha256"] for n,a in artifacts.items())
    sbom = json.loads(documents["sbom.cdx.json"])
    sbom_sha = {r["name"]:r["hashes"][0]["content"] for r in sbom["components"] if r.get("hashes")}
    assert all(sbom_sha[k] == artifacts[k]["sha256"] for k in ("Channel.zip","Bridge.exe","Installer.exe"))
    for alias, target in manifest["aliases"].items():
        assert artifacts[alias] == artifacts[target]
    assert profile["profile"]["profiles"][name] == {"optimized":"-optimize+","diagnostic":"-optimize-"}[name]
    profile_links[name] = artifacts
assert data["historical_build_not_reexecuted"] and not data["actual_artifact_identity_matches"]
row.update({"historical_revision": historical, "historical_tree": data["historical_tree"], "historical_sources_per_profile":79, "supporting_documents":8, "artifact_records":10,
            "finding": "Dos perfiles ligados al árbol histórico exacto por fuente, manifiesto, sumas, SBOM y validación; los alias ZIP comparten identidad y los binarios de cada perfil mantienen sus diferencias.",
            "boundary": "Aceptación de trazabilidad de los registros; cinco identidades registradas no equivalen a recuperación de binarios ni build actual."})

folder, row, proof = proofs["Q02-03"]
matrix = read(folder + "artifact-search.json")
assert matrix["profiles"] == proof["profiles"] and matrix["revision"] == historical
keys = {(a["profile"], a["name"]) for a in matrix["profiles"]}
assert len(keys) == 10 and len({r["sha256"] for r in matrix["profiles"]}) == 5
for item in matrix["profiles"]:
    stats = profile_links[item["profile"]][item["name"]]
    assert (item["size"], item["sha256"]) == (stats["bytes"],stats["sha256"])
    assert item["disposition"] == "not_located_in_examined_scope" and not item["byte_matches"]
assert not matrix["exact_identity_matches"]
negative = matrix["candidate_size_matches"][1]
_, rev, oid, path = negative["locator"].split(":",3)
bad = blob(path, rev)
assert len(bad) == negative["size"] and sha(bad) == negative["sha256"]
assert sha(bad) not in {r["sha256"] for r in matrix["profiles"]}
row.update({"five_identities":[{"bytes":size,"sha256":digest} for size,digest in sorted({(r["size"],r["sha256"]) for r in matrix["profiles"]})],
            "artifact_records":10,"negative_control_replayed":negative,
            "finding":"Diez registros y cinco identidades reproducen las fuentes históricas. Un candidato del tamaño correcto se rechaza por SHA distinto.",
            "boundary":"Se acepta la matriz y disposición de búsqueda histórica acotada, no la inexistencia de objetos, la recuperación de bytes, el build ni la ejecución. No se repitió la búsqueda amplia."})
print(json.dumps(report, ensure_ascii=False, indent=2))
