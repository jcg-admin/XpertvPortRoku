"""Verifica evidencias de criterios y termina sólo el alcance adjudicado."""

import project_management_reconciliation as audit
import project_management_scoped_termination as termination
import project_management_roku_dossiers as roku_dossiers
import project_management_coordination_dossiers as coordination_dossiers
import project_management_quality_cut as quality_cut

BASE = "ffe20d5aecb298f1431833b6449f534980549509"


def require(ok, key):
    """Rechaza un criterio sin sustento específico del alcance."""
    if not ok:
        raise ValueError(f"Unverified completion receipt: {key}")


def verify(root, task, spec, data):
    """Comprueba resultados, sobriedad de alcance y objetos de prueba congelados."""
    key = task["id"]
    kind = spec["review_receipt"]["kind"]
    if kind == "bridge_isolated_replay":
        termination.verify_bridge_isolated_replay(root, task, spec, data)
    elif kind == "native_cut_documentary":
        termination.verify_native_cut_documentary(root, task, spec, data)
    elif kind == quality_cut.KIND:
        quality_cut.verify(root, task, spec, data)
    elif kind == coordination_dossiers.KIND:
        coordination_dossiers.verify(root, task, spec, data)
    elif kind == "roku_historical_dossier":
        roku_dossiers.verify(root, task, spec, data)
    elif kind == "bridge_documentary":
        termination.verify_bridge_documentary(root, task, spec, data)
    elif kind == "r04_retirement_documentary":
        termination.verify_r04_retirement(root, task, spec, data)
    elif kind == "q01_documentary":
        termination.verify_q01_documentary(root, task, spec, data)
    elif kind == "parallel_documentary":
        termination.verify_parallel_documentary(root, task, spec, data)
    elif kind == "bounded_termination":
        termination.verify(root, task, spec, data)
    elif kind == "roku_model":
        item = audit.index_unique(data["tasks"], "task")[key]
        expected = 6 if key.endswith("R02-04") else 5
        require(data["revision"] == BASE and item["scope"] == "MODEL_ORACLE_ONLY"
                and item["original_status"] == "awaiting_review"
                and item["exact_results_match"] and not item["required_task_dependencies"]
                and spec["scope"] == "isolated_lab"
                and item["criteria"] == task["acceptance"]
                and item["counts"] == {"PASS_MODEL": expected, "NEGATIVE_REJECTED": 2}, key)
        for path, expected in item["input_sha256"].items():
            require(audit.digest(audit.git(root, "show", f"{BASE}:{path}")) == expected, key)
    elif kind in {"installer_model", "sta_model"}:
        require(data["review_revision"] == BASE and data["task"] == key
                and not data["acceptance_granted"] and spec["scope"] == "isolated_lab", key)
        directory = spec["review_receipt"]["path"].rsplit("/", 1)[0]
        prefix = "d04" if kind == "installer_model" else "d05"
        expected = (11, 18) if prefix == "d04" else (3, 8)
        for phase, count in zip(("red", "green"), expected, strict=True):
            section = data["replay"][phase]
            raw = (root / f"{directory}/{prefix}-{phase}.json").read_bytes()
            payload = audit.read(root, f"{directory}/{prefix}-{phase}.json")
            require(audit.digest(raw) == section["sha256"] and payload["passed"] == count
                    and payload["total"] == expected[1], key)
        if prefix == "d04":
            proof = f"{directory}/d04-truth-table.json"
            require(set(data["families"]) == {"authority", "configuration", "cleanup", "distribution",
                                             "evidence", "identity", "manual", "provisional"}
                    and data["prior_matrix"]["boundaries"] == 8
                    and len(audit.read(root, proof)) == 384
                    and audit.digest((root / proof).read_bytes()) ==
                    data["new_independent_contract_cases"]["sha256"], key)
        else:
            require(not data["native_closed"] and len(data["profile_obligations"]) == 16
                    and all(x["native_result"] == "NOT_RUN" for x in data["profile_obligations"])
                    and data["exact_identities_verified"] == len(data["objects"]) == 9
                    and data["independent_cross_checks"]["cases"] == 8, key)
            for obj in data["objects"]:
                raw = audit.git(root, "show", f"{BASE}:{obj['path']}")
                require(len(raw) == obj["bytes"] and audit.digest(raw) == obj["sha256"], key)
    elif kind == "quality_document":
        item = data["tasks"][key]
        require(data["review_base"] == BASE and not data["native_or_consumer_execution"]
                and item["disposition"] == "eligible_for_bounded_documentary_acceptance"
                and spec["scope"] == "documentary_deliverable"
                and item["historical_state"] == "awaiting_review"
                and [c["criterion"] for c in item["criteria"]] == task["acceptance"]
                and all(x["status"] == "met_with_documentary_boundary" for x in item["criteria"])
                and item["patches_forward_and_reverse"], key)
        for path, digest in ((item["authority"], item["contract_sha256"]),
                             (item["evidence_locator"], item["evidence_sha256"])):
            require(audit.digest(audit.git(root, "show", f"{BASE}:{path}")) == digest, key)
    elif kind == "private_document":
        require(data["scope"] == "private_objects_separate_only_identity_reported"
                and data["strict_fsck"] == "PASS" and not data["private_objects_published"]
                and not data["private_history_merged"]
                and data["authorization_incident"]["resolved_with_user_attachments"]
                and not data["native_obligations"]["executed"] and data["installer_statically_mapped"]
                and spec["scope"] == "documentary_deliverable", key)
        item = data["tasks"][key]
        require(item["documentary_complete"], key)
        originals = data["exact_originals"]
        prior = audit.read(root, ".agents/workspace/agent-engineering/runs/coord-post-milestone/"
                                "documentary-acceptance-qa.json")["tasks"]["XPR-TSK-ASIS-D01-03"]
        for old in prior["unresolved_exact_bytes"]:
            require(originals[old["path"]] == {"bytes": old["bytes"], "sha256": old["sha256"]}, key)
        if key.endswith("D01-03"):
            require(item["previous_missing_sources_now_exact"] == 2
                    and item["baseline_population"] == prior["identity_population"], key)
        else:
            manifest = item["manifest"]
            proof = audit.read(root, manifest)
            require(audit.digest((root / manifest).read_bytes()) == item["manifest_sha256"]
                    and len(proof["files"]) == item["outputs_verified"]
                    and len(proof["inputs"]) == item["input_count"], key)
            for entry in proof["inputs"]:
                path = entry["path"]
                if path in originals:
                    require(originals[path]["sha256"] == entry["sha256"], key)
                else:
                    revision = ("33648adc33f5792723d5ea441dcd17d1c825e78a"
                                if path.endswith("XuperTvBridge.cs") else BASE)
                    require(audit.digest(audit.git(root, "show", f"{revision}:{path}"))
                            == entry["sha256"], key)
    else:
        raise ValueError(f"Unknown completion evidence kind: {kind}")
