"""Comprueba cierres documentales y de modelos sin trasladarlos al producto."""

import json
from collections import Counter

import project_management_reconciliation as audit

BASE = "6d0781c99b68c715af214cd4af8ddb89d4b04e18"
INPUTS = {
    "results.json": "d6540a86adea245478f9fb21c09c219e02614911080644ef39ee9fdb6cf48467",
    "installer-boundaries.json": "eb541cd70546a23a29cdaa4fa00f64f8f1065bbc7f50448d40ba0ef8645c2d7c",
    "zip-results.json": "4408824a81de5b837658f2f166b035093b129cee0a8ef3c0894ccdc6ee8061c1",
    "authority-results.json": "f56140f39ca88e9d2c7d1e668597e7b383492ac4a256c1bf0d0066f5c367f03e",
}


def require(condition, key):
    """Rechaza la promoción de una evidencia sin identidad o alcance."""
    if not condition:
        raise ValueError(f"Unverified scoped termination: {key}")


def pinned(root, entry, default_revision=BASE):
    """Lee los bytes de la revisión indicada, no los de una ruta mutable."""
    raw = audit.git(root, "show", f"{entry.get('revision', default_revision)}:{entry['path']}")
    require(len(raw) == entry.get("bytes", len(raw)) and audit.digest(raw) == entry["sha256"],
            entry["path"])
    return raw


def windows_matrix(matrix):
    """Verifica cruces completos y evita que una fila de matriz se vuelva PASS nativo."""
    rows = matrix["rows"]
    expected = {(f"N{index:02d}", profile) for index in range(1, 9)
                for profile in ("diagnostic", "optimized")}
    require(len(rows) == 16 and not matrix["executed"]
            and len(matrix["profiles"]) == 4 and len(matrix["probes"]) == 5
            and {(r["obligation"]["id"], r["profile"]["profile"]) for r in rows} == expected
            and all(r["owners"] and r["isolable"] and r["closure_oracle"]
                    and not r["profile"]["native_executed"] and not r["obligation"]["native_executed"]
                    and r["status"] == "native_pending" for r in rows)
            and Counter(r["obligation"]["id"] for r in rows if r["missing_probe"]) ==
            {"N04": 2, "N06": 2, "N07": 2, "N08": 2}, "Windows STA matrix")


def audio_model(report, original_results):
    """Conserva el control negativo y separa el modelo de la salida audible."""
    cases = report["cases"]
    require(report["scope"] == "MODEL_ORACLE_ONLY" and not report["product_accepted"]
            and not report["desktop"]["medium_recovered"]
            and report["desktop"]["outputs"] == 6 and report["desktop"]["distinct_pids"] == 6
            and cases == original_results and len({case["id"] for case in cases}) == 8
            and Counter(r["verdict"] for r in cases) == {"PASS_MODEL": 7, "NEGATIVE_REJECTED": 1}
            and all((r["observed"] == r["expected"]) == (r["verdict"] == "PASS_MODEL") for r in cases),
            "Roku audio model")


def verify(root, task, spec, data):
    """Comprueba autoridad, custodia y cada veredicto de terminación de este lote."""
    key = task["id"]
    item = data["tasks"][key]
    require(data["review_revision"] == BASE and item["criteria"] == task["acceptance"]
            and item["scope"] == spec["scope"] and item["boundary"] == spec["boundary"]
            and item["proof"] == spec["proof"]["path"]
            and item["historical_state"] == "awaiting_review", key)
    board = json.loads(pinned(root, item["authority"]))
    authoritative = audit.index_unique(board["tasks"])[key]
    require(authoritative["acceptance"] == item["criteria"]
            and authoritative["dependencies"] == task["dependencies"]
            and json.loads(pinned(root, item["original_state"]))["state"] == "awaiting_review", key)
    for entry in item["files"]:
        pinned(root, entry)
    proof = audit.read(root, item["proof"])
    if key.endswith(("D04-01", "D04-02", "D04-03")):
        custody = data["private_custody"]
        all_inputs = custody["originals"][1:] + custody["local_public_originals"]
        require({x["path"].rsplit("/", 1)[-1]: x["sha256"] for x in all_inputs} == INPUTS
                and custody["inc_0017_recovered_strict_fsck"] == "PASS"
                and custody["inc_0018_local_delivery"] == "NOT_TRANSFERRED"
                and not custody["exported_originals"], key)
        prior = json.loads(pinned(root, custody["prior_intake"]))
        require(all(e["sha256"] in json.dumps(prior) for e in custody["local_public_originals"]), key)
        for entry in custody["local_public_originals"]:
            pinned(root, entry)
        require(all(data["installer_static_checks"].values()), key)
        if key.endswith("D04-02"):
            pinned(root, data["ota_source"])
        elif key.endswith("D04-03"):
            require({r["id"] for r in proof["findings"]} == {f"D04-F{i:02d}" for i in range(1, 7)}
                    and {r["id"] for r in proof["authority_obligations"]} ==
                    {f"AUT-{i:02d}" for i in range(1, 8)} and proof["sem05"]["id"] == "SEM-05"
                    and all(r["missing_oracle"] for r in proof["boundaries"]), key)
    elif key.endswith("D05-03"):
        windows_matrix(proof)
    else:
        report_ref = item["independent_report"]
        raw = (root / report_ref["path"]).read_bytes()
        require(audit.digest(raw) == report_ref["sha256"], key)
        report = json.loads(raw)
        require(report["base"] == BASE and report["task"] == key, key)
        if key.endswith("R04-03"):
            require(report["scope"] == "documentary_static_only"
                    and not report["ready"]["required_dependencies"]
                    and len(report["manifest_entries"]) == 9
                    and report["authenticated_routines"] == 10
                    and len(report["historical_evidence"]) == 5
                    and report["header_observations"]["H08"]["cancelCalls"] == 1, key)
            for entry in report["historical_evidence"] + report["manifest_entries"]:
                pinned(root, entry)
        elif key.endswith("R05-04"):
            pinned(root, report["desktop"])
            replay = (root / report_ref["path"]).with_name("r05-replay.json").read_bytes()
            require(audit.digest(replay) == report["replay_sha256"]
                    and json.loads(replay)["results"] == proof["results"], key)
            audio_model(report, proof["results"])
        else:
            require(False, key)
