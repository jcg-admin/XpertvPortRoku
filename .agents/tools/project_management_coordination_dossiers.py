"""Coteja expedientes de coordinación parcialmente ejecutados."""

from collections import Counter
import json

import project_management_reconciliation as audit
from project_management_scoped_termination import pinned, require

PARTIAL_TASKS = {"XPR-TSK-ASIS-C02-01", "XPR-TSK-ASIS-C03-01"}
KIND = "coordination_documentary_dossier"
BASELINE = "507abdf6a521c515f83aeaaf4d85dfdf0ff8888c"
DIMENSIONS = {"admission", "renewal", "ota", "destination", "effect"}


def verify(root, task, spec, data):
    """Exige autoridad, alcance y evidencia distinta por control."""
    key = task["id"]
    item = data["tasks"][key]
    require(key in PARTIAL_TASKS and task["observed_status"] == "partial_execution"
            and not task["dependencies"] and item["criteria"] == task["acceptance"]
            and not data["native_execution"] and not data["real_ota"]
            and item["boundary"] == spec["boundary"]
            and spec["scope"] == "documentary_deliverable", key)
    if key.endswith("C02-01"):
        require(data["review_revision"] == BASELINE and data["executions_added"] == 0, key)
        rows = audit.index_unique(item["matrix"], "dimension")
        require(set(rows) == DIMENSIONS, key)
        for row in rows.values():
            require(bool(row["observation"]) and bool(row["gap"]) and bool(row["evidence"]), key)
            for source in row["sources"]:
                raw = pinned(root, source, BASELINE)
                first, last = source["lines"]
                require(1 <= first <= last <= len(raw.splitlines()), key)
            require(set(row["evidence"]) <= set(item["observations"]), key)
        observations = {name: json.loads(pinned(root, entry, BASELINE))
                        for name, entry in item["observations"].items()}
        for name, expected in {"consolidation": 22, "evolution": 31, "dynamic": 7}.items():
            value = observations[name]
            require(value["passed"] == len(value["cases"]) == expected
                    and value["network_calls"] == 0, key)
        require(observations["model"]["passed"] == len(observations["model"]["cases"]) == 16
                and len(observations["destinations"]["rows"]) == 11
                and Counter(x["state"] for x in observations["semantics"]["dimensions"]) == {"open": 5}
                and observations["references"]["missing"] == [], key)
    else:
        require(item["python"]["observed"] != item["python"]["historical"]
                and not item["historical_equivalence"] and item["sphinx"]["exit"] == 0
                and item["plantuml"]["exit"] == 0, key)
        revision = data["review_revision"]
        audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
        require(audit.git(root, "rev-parse", f"{revision}:doc").decode().strip()
                == item["source_tree"], key)
        lots = json.loads(pinned(root, item["x02_authority"], revision))
        files = set(lots["lots"]["plantuml"]["files"] + lots["lots"]["python_docs"]["files"])
        declared = {obj["file"]: obj["hashes"]["sha256"] for obj in lots["entries"]
                    if obj["file"] in files}
        require(len(declared) == 30 and item["x02_verified"] == declared, key)
        require(item["sphinx"]["warnings"] == 0 and item["sphinx"]["html"] > 0
                and item["plantuml"]["valid_xml"] == len(item["plantuml"]["outputs"]) == 33
                and item["plantuml"]["outputs"] == item["plantuml"]["independent_outputs"], key)
        for name in ("sphinx", "plantuml"):
            log = item[name]["log"]
            raw = (root / log["path"]).read_bytes()
            require(audit.digest(raw) == log["sha256"], key)
            if name == "sphinx":
                require(b"build succeeded" in raw and b"WARNING:" not in raw, key)
