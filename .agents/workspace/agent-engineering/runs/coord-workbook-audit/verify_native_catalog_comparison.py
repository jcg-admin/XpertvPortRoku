"""Coteja poblaciones de catálogo sin ejecutar el kit de Windows."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

HISTORICAL = (
    ".agents/workspace/product-characterization/runs/"
    "worker-desktop-characterization-wave-four/case_results.json"
)
NEARBY = {
    "Installer current provisional is retained":
        ("Installer current provisional becomes the selected package",),
    "Installer missing provisional cleanup is idempotent": (
        "Installer missing provisional retirement is silent and idempotent",
        "Installer native retirement treats a missing owned path idempotently",
    ),
    "Installer locked stale provisional remains rejected":
        ("Installer locked stale provisional remains rejected on NTFS",),
    "Installer stale provisional is discarded":
        ("Installer sequence stale before write", "Installer sequence stale provisional retirement retry"),
    "Installer close failure has no durable retry":
        ("Installer close retries outstanding retirements", "Installer denied retirement resumes after reopening"),
}


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def require(test, message):
    if not test:
        raise ValueError(message)


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("repository", type=Path)
    args.add_argument("kit", type=Path)
    arg = args.parse_args()
    source = (arg.repository / HISTORICAL).read_bytes()
    historical = json.loads(source)["cases"]
    old = {x["name"]: (i, x) for i, x in enumerate(historical)}
    with ZipFile(arg.kit) as kit:
        catalog = kit.read("expected-cases.txt")
        metadata = json.loads(kit.read("native-kit.json"))
        require(sha(kit.read("DesktopCharacterization.exe")) == metadata["executable_sha256"],
                "Kit executable digest mismatch")
    new = catalog.decode().splitlines()
    require(len(old) == len(historical) == 113 and len(new) == len(set(new)) == 120,
            "Unexpected or duplicated catalog population")
    require(set(old) - set(new) == set(NEARBY), "Historical-only population differs")
    require(all(case["net48"] == "NOT_RUN" for _, case in old.values()), "Historical native verdict differs")
    require(metadata["status"] == "COMPILED_NOT_RUN", "Unexpected native kit status")
    require(all(set(names) <= set(new) for names in NEARBY.values()), "Behavior locator unavailable")
    rows = []
    for line, name in enumerate(new, 1):
        prior = old.get(name)
        rows.append({
            "case_label": name, "case_locator": f"expected-cases.txt:{line}",
            "historical_locator": f"{HISTORICAL}#/cases/{prior[0]}" if prior else None,
            "linkage": "same_exact_label_not_equivalence" if prior else "current_only_label",
            "native_execution": "NOT_RUN",
        })
    require(sum(row["historical_locator"] is not None for row in rows) == 108,
            "Unexpected exact overlap")
    print(json.dumps({
        "historical_catalog": HISTORICAL, "historical_sha256": sha(source),
        "candidate_catalog_sha256": sha(catalog), "candidate_archive_sha256": sha(arg.kit.read_bytes()),
        "kit_revision_as_declared": metadata["revision"],
        "executable_sha256": metadata["executable_sha256"],
        "counts": {"historical": 113, "current": 120, "exact_label_overlap": 108,
                   "historical_only": 5, "current_only": 12, "native_executed": 0},
        "historical_only": [
            {"case_label": name, "historical_locator": f"{HISTORICAL}#/cases/{old[name][0]}",
             "related_current_labels_not_equivalent": names, "native_execution": "NOT_RUN"}
            for name, names in NEARBY.items()
        ],
        "current_catalog": rows,
    }, indent=2))


if __name__ == "__main__":
    main()
