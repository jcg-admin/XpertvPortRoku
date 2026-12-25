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


def bounded_search(report, original):
    """Distingue búsqueda terminada de recuperación de binarios."""
    budget = original["archive_budget"]
    identities = original["identities"]
    require(report["records_exact"] == len(original["historical_records"]) == 10
            and report["distinct_identities"] == len(identities) == 5
            and len({i["sha256"] for i in identities}) == 5
            and all(i["disposition"] == "not_located_in_examined_scope" and not i["matches"]
                    for i in identities)
            and not original["size_candidates"] and report["candidate_sizes_in_public_git_scope"] == 0
            and report["original_artifacts_found"] == 0 and report["exact_binary_obligation"] == "pending"
            and original["negative_control"] == "equal_size_distinct_sha256 PASS"
            and report["independent_matcher_positive_and_negative_control"] == "PASS"
            and report["archive_members_reported"] == budget["members"] == 797
            and budget["declared_bytes"] <= budget["max_bytes"] == 268435456
            and budget["members"] <= budget["max_members"] == 10000
            and budget["max_archive_levels"] == 2 and not budget["exhausted"], "bounded search")


def additional_review(root, key, item, proof):
    """Verifica entregables de búsqueda y de propuesta reversible."""
    artifacts = {}
    for entry in item["attachments"]:
        path = root / entry["path"]
        artifacts[path.name] = path.read_bytes()
        require(audit.digest(artifacts[path.name]) == entry["sha256"], key)
    if key.endswith("D04-08"):
        report = json.loads(artifacts["d04-overlay-review.json"])
        require(report["review_revision"] == BASE and report["task"] == key
                and report["relations"] == {"REFERENCE_REVIEW_PENDING": 7,
                    "ACTIVE_CONSUMER_RUNTIME_OR_AUTHORITY_PENDING": 15}
                and sum(report["relation_dispositions"].values()) == len(proof["relations"]) == 22
                and len(report["retentions_verified"]) == 9 and report["reversible_rows"] == 51
                and report["aggregate_unchanged"] and not report["historical_consumers_executed"]
                and not report["acceptance_granted"]
                and set(report["negative_controls"]) == {"collision", "missing", "drift"}, key)
        patch = artifacts["d04-document-overlay.patch"].decode()
        require([line for line in patch.splitlines() if line.startswith("diff --git ")] ==
                ["diff --git a/doc/requirements/installer-contracts.rst "
                 "b/doc/requirements/installer-contracts.rst"], key)
    else:
        original = next(p for p in item["files"] if p["path"].endswith("/artifact-search-new.json"))
        report = json.loads(artifacts["q02-bounded-search-verification.json"])
        require(report["task"] == key and not report["archive_rescan_performed"], key)
        bounded_search(report, json.loads(pinned(root, original)))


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
    elif key.endswith(("D04-08", "Q02-04")):
        additional_review(root, key, item, proof)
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


def verify_parallel_documentary(root, task, spec, data):
    """Verifica las entregas de ingeniería conciliadas en paralelo al libro."""
    key = task["id"]
    item = data["tasks"][key]
    original = json.loads(pinned(root, item["authority"]))
    reference = audit.index_unique(original["tasks"])[key]
    require(not data["native_execution"] and not data["product_acceptance"]
            and spec["scope"] == "documentary_deliverable"
            and not reference["dependencies"] and item["criteria"] == task["acceptance"] == reference["acceptance"]
            and item["boundary"] == spec["boundary"]
            and json.loads(pinned(root, item["state"]))["state"] == "awaiting_review", key)
    for entry in item["files"]:
        pinned(root, entry)
    if key.endswith("D03-01"):
        hashes = ("6a9b4b19db2e5960cd32cb2a60c73c68027770dd347c69410a2beab26c43f2a6",
                  "491c268c02873b8e29c0dd7b194f10602b0a094b93e6aa524b5f59dad5d72603")
        require(tuple(audit.digest(pinned(root, e)) for e in item["exact_sources"]) == hashes, key)
    elif key.endswith("R04-01"):
        info = item["report"]
        raw = (root / info["path"]).read_bytes()
        require(audit.digest(raw) == info["sha256"], key)
        report = json.loads(raw)
        require(report["task"] == key and report["base"] == data["base"]
                and report["scope"] == "documentary_static_only"
                and not report["native_run"] and not report["product_accepted"]
                and len(report["manifest_files"]) == 7 and len(report["historical_evidence"]) == 5
                and len(report["source_localizers"]) == 7 and len(report["destination_preimages"]) == 5, key)
        for entry in report["historical_evidence"]:
            pinned(root, entry)
        for entry in report["source_localizers"].values():
            path = entry["path"]
            content = audit.git(root, "show", f"{entry['source_revision']}:{path}")
            start, end = entry["lines"]
            require(audit.digest(content) == entry["source_sha256"]
                    and audit.digest(b"".join(content.splitlines(keepends=True)[start-1:end])) ==
                    entry["routine_sha256"], key)
    else:
        require(False, key)


def verify_q01_documentary(root, task, spec, receipt):
    """Comprueba el recibo privado sin integrar objetos ni ejecutar consumidores."""
    key = "XPR-TSK-ASIS-Q01-02"
    require(task["id"] == key and spec["scope"] == "documentary_deliverable"
            and task["dependencies"] == ["XPR-TSK-ASIS-Q01-01"]
            and receipt["strict_fsck"] == "PASS" and not receipt["reexecuted"]
            and not receipt["private_bytes_exported"] and not receipt["instrument_proposal_activated"]
            and receipt["cst_scope"] == "not_attributed" and not receipt["product_accepted"], key)
    raw = (root / receipt["original_evidence"]).read_bytes()
    require(audit.digest(raw) == receipt["original_evidence_sha256"], key)
    original = json.loads(raw)
    source = original["candidate_inc0019"]
    require(len(receipt["logs"]) == 11 and all(row["bytes"] > 0 for row in receipt["logs"])
            and [{k: v for k, v in row.items() if k != "bytes"} for row in receipt["logs"]] == source["logs"]
            and receipt["prior_executions"] == sum(row["declared_executions"] for row in source["logs"]) == 127
            and receipt["oracle_record"] == source["oracle_record"]
            and set(receipt["unchanged_ast"]) == set(source["oracle_record"]["unchanged_ast"])
            and set(receipt["changed_instrumentation"]) == set(source["oracle_record"]["changed_instrumentation"])
            and receipt["active_routes"] == original["active_routes"]
            and receipt["cost"] == source["cost"], key)


def verify_r04_retirement(root, task, spec, data):
    """Acepta el mapeo, no el efecto físico ni la duración exacta."""
    key = "XPR-TSK-ASIS-R04-02"
    item = data["tasks"][key]
    boundary = item["boundary"]
    require(task["id"] == key and item["criteria"] == task["acceptance"]
            and task["dependencies"] == [item["prerequisite"]]
            and spec["scope"] == "documentary_deliverable" and spec["boundary"] == boundary
            and item["render"] == "NOT_EXECUTED" and not item["native"], key)
    for entry in item["files"]:
        pinned(root, entry, data["base"])
    original = audit.read(root, item["original"])
    require(original["state"] == "awaiting_review" and len(item["files"]) == 7, key)
    observed = audit.read(root, item["findings"])
    require(len(observed["historical_evidence"]) == 2 and len(observed["source_localizers"]) == 5, key)
    for entry in observed["historical_evidence"]:
        pinned(root, entry)
    for entry in observed["source_localizers"].values():
        raw = audit.git(root, "show", f"{entry['source_revision']}:{entry['path']}")
        first, last = entry["lines"]
        require(audit.digest(raw) == entry["source_sha256"]
                and audit.digest(b"".join(raw.splitlines(keepends=True)[first-1:last])) ==
                entry["routine_sha256"], key)


def verify_bridge_documentary(root, task, spec, receipt):
    """Comprueba criterios de sesión y custodia, no ejecución de red."""
    key = task["id"]
    item = receipt["tasks"][key]
    require(not receipt["private_bytes_exported"] and not item["native"]
            and item["executions_added"] == 0 and spec["scope"] == "documentary_deliverable"
            and item["criteria"] == task["acceptance"] and item["boundary"] == spec["boundary"], key)
    authority = json.loads(pinned(root, item["authority"]))
    require(audit.index_unique(authority["tasks"])[key]["acceptance"] == item["criteria"]
            and json.loads(pinned(root, item["original"]))["state"] == "awaiting_review", key)
    proof = json.loads(pinned(root, item["proof"]))
    for record in item["evidence"]:
        pinned(root, record)
    if key.endswith("D02-01"):
        known = {x["path"]: x["sha256"] for finding in proof["findings"] for x in finding["evidence"]}
        require(len(item["evidence"]) == 9 and len(item["exact_public"]) == 3
                and len(item["exact_private"]) == 2, key)
        for obj in item["exact_public"]:
            require(audit.digest(pinned(root, obj)) == known[obj["path"]], key)
        for path, obj in item["exact_private"].items():
            require(obj["verified"] and obj["bytes"] > 0 and known[path] == obj["sha256"], key)
    elif key.endswith("R02-01"):
        require(len(item["evidence"]) == 7 and len(item["historical"]) == 4
                and len(item["localizers"]) == 5, key)
        for obj in item["historical"]:
            pinned(root, obj)
        for obj in item["localizers"]:
            raw = audit.git(root, "show", f"{obj['source_revision']}:{obj['path']}")
            first, last = obj["lines"]
            require(audit.digest(raw) == obj["source_sha256"]
                    and audit.digest(b"".join(raw.splitlines(keepends=True)[first-1:last])) ==
                    obj["routine_sha256"], key)
    else:
        require(False, key)


def verify_native_cut_documentary(root, task, spec, receipt):
    """Verifica decisiones documentales sin transferir los resultados de Windows."""
    key = task["id"]
    item = receipt["tasks"][key]
    authority = audit.index_unique(json.loads(pinned(root, item["authority"]))["tasks"])[key]
    require(not receipt["private_bytes_exported"] and not item["product"]
            and spec["scope"] == "documentary_deliverable" and spec["boundary"] == item["boundary"]
            and task["acceptance"] == item["criteria"] == authority["acceptance"]
            and task["dependencies"] == item["dependencies"] == authority["dependencies"]
            and json.loads(pinned(root, item["original"]))["state"] == "awaiting_review", key)
    manifest = json.loads(pinned(root, item["manifest"]))
    require(len(manifest["files"]) == len(item["files"]), key)
    for entry in item["files"] + item["exact_sources"]:
        pinned(root, entry)
    if key.endswith(("D01-01", "D01-02")):
        rows = json.loads(pinned(root, item["matrix"]))
        require(Counter(x["level"] for x in rows) == {5: 130, 6: 34}
                and len({(x["component"], x["token"]) for x in rows}) == 164, key)
        if key.endswith("D01-02"):
            prior = json.loads(pinned(root, item["private_prior_receipt"]))
            require(not any(x["promotion"] for x in rows) and len(item["exact_sources"]) == 4
                    and prior["exact_originals"]["research/worker02/inc-0017/native-obligations.json"] ==
                    {"bytes": 9760, "sha256": "d9580ec6f8db868bbeb4d85dba2870851b5ea5cc472fd02a9e96a4c8c289c531"}, key)
    elif key.endswith("D02-02"):
        require(item["exact_sources"][0]["sha256"] ==
                "6a9b4b19db2e5960cd32cb2a60c73c68027770dd347c69410a2beab26c43f2a6", key)
    elif key.endswith("D03-02"):
        tracks = json.loads(pinned(root, item["exact_sources"][-1]))
        require(len(tracks) == 6 and [x["language"] for x in tracks] ==
                ["spa", "spa", "eng", "und", "fra", "por"] and len({x["pid"] for x in tracks}) == 6, key)
    elif key.endswith("R02-02"):
        require(len(item["exact_sources"]) == 3 and len(item["localizers"]) > 0, key)
        for entry in item["localizers"]:
            raw = audit.git(root, "show", f"{entry['source_revision']}:{entry['path']}")
            a, z = entry["lines"]
            require(audit.digest(raw) == entry["source_sha256"]
                    and audit.digest(b"".join(raw.splitlines(keepends=True)[a-1:z])) == entry["routine_sha256"], key)
    else:
        require(False, key)


def verify_bridge_isolated_replay(root, task, spec, receipt):
    """Rechaza equivalencia productiva a partir de un oráculo sintético."""
    key = "XPR-TSK-ASIS-D02-04"
    item = receipt["tasks"][key]
    require(task["id"] == key and task["acceptance"] == item["criteria"]
            and item["scope"] == spec["scope"] == "isolated_lab"
            and item["boundary"] == spec["boundary"] and not item["native_execution"], key)
    for entry in item["inputs"]:
        require(audit.digest((root / entry["path"]).read_bytes()) == entry["sha256"], key)
    for name, (passed, code) in {"red": (5, 1), "green": (18, 0)}.items():
        phase = item["phases"][name]
        raw = (root / phase["replay"]).read_bytes()
        payload = json.loads(raw)
        historic = audit.read(root, phase["frozen"])
        require(phase["exit"] == code and phase["pass"] == payload["passed"] == passed
                and audit.digest(raw) == phase["sha256"] and payload["total"] == 18
                and {k: v for k, v in payload.items() if k != "python"} ==
                {k: v for k, v in historic.items() if k != "python"}, key)
        require({"admission_before_sid", "retained_result", "host_change", "foreign_callback",
                 "retire_without_sid", "retire_vs_finish"} <= {r["family"] for r in payload["results"]},
                "Missing isolated model family")
