"""Reejecuta D04-04 por revisión y discrimina las ocho fronteras."""
import argparse
from collections import Counter
import hashlib
import itertools
import json
from pathlib import Path
import platform
import subprocess
import sys

D04 = ".agents/workspace/installer-decompilation/runs/w02-as-is-0003/XPR-TSK-ASIS-D04-04"
D04_PRE = ".agents/workspace/installer-decompilation/runs/w02-as-is-0002/XPR-TSK-ASIS-D04-03"
FAMILIES = {"authority", "identity", "evidence", "manual", "configuration",
            "distribution", "provisional", "cleanup"}
FAULTS = {2, 3, 4, 15, 16, 17, 18}


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("repo", type=Path)
    cli.add_argument("workspace", type=Path)
    cli.add_argument("--revision", default="ffe20d5aecb298f1431833b6449f534980549509")
    args = cli.parse_args()
    args.workspace.mkdir()
    raw = lambda path: subprocess.check_output(
        ["git", "-C", str(args.repo), "show", f"{args.revision}:{path}"])
    digest = lambda data: hashlib.sha256(data).hexdigest()

    input_hashes = {}
    for location in (D04, D04_PRE):
        manifesto = json.loads(raw(location + "/manifest.json"))
        for entry in manifesto["entries"]:
            path = entry["path"] if entry["path"].startswith(".agents/") else location + "/" + entry["path"]
            data = raw(path)
            assert len(data) == entry.get("size", entry.get("bytes"))
            assert digest(data) == entry["sha256"], path
            input_hashes[path] = digest(data)
            if location == D04 and entry["path"] in {"fixtures.json", "tests/models.py", "tests/run_cases.py"}:
                item = args.workspace / entry["path"]
                item.parent.mkdir(exist_ok=True)
                item.write_bytes(data)
    matrix = json.loads(raw(D04_PRE + "/package-effect-matrix.json"))
    assert len(matrix["boundaries"]) == 8
    assert len(matrix["findings"]) == 6
    assert len(matrix["authority_obligations"]) == 7
    assert matrix["fail_closed"] and matrix["limits_unchanged"] and matrix["no_ota"]
    fixture = json.loads((args.workspace/"fixtures.json").read_bytes())["cases"]
    assert set(Counter(x["family"] for x in fixture)) == FAMILIES
    assert len({x["id"] for x in fixture}) == len(fixture) == 18
    replay = {}
    for mode, exit_code in (("red", 1), ("green", 0)):
        # La ruta de módulos local es explícita y el código proviene de Git.
        command = [sys.executable, "-E", "-s", "-B", "tests/run_cases.py", mode]
        process = subprocess.run(command, cwd=args.workspace, capture_output=True, timeout=15)
        assert not process.stderr and process.returncode == exit_code
        path = args.workspace / (mode + ".json")
        path.write_bytes(process.stdout)
        result = json.loads(process.stdout)
        historical = json.loads(raw(f"{D04}/tests/{mode}.json"))
        assert result["results"] == historical["results"]
        faults = {int(x["id"].split("-")[-1]) for x in result["results"] if not x["pass"]}
        assert faults == (FAULTS if mode == "red" else set())
        replay[mode] = {"command": command[1:], "exit": process.returncode,
                        "passed": result["passed"], "total": result["total"],
                        "sha256": digest(process.stdout), "faults": sorted(faults)}

    scope = {}
    model = (args.workspace/"tests/models.py").read_bytes()
    exec(compile(model, "<Git model, pure synthetic>", "exec"), scope)
    package = scope["package"]
    grid = []
    fields = ("valid_zip", "manifest_match", "identity_match", "revision_match",
              "confirmation_ok", "selection_current", "prepared")
    for authority, values in itertools.product(("current", "absent", "revoked"),
                                               itertools.product((False, True), repeat=7)):
        facts = dict(zip(fields, values))
        required_for_admission = {f for f in fields[:4]}
        observed_flags = {f for f, enabled in facts.items() if enabled}
        admitted = authority == "current" and required_for_admission <= observed_flags
        confirmed = authority == "current" and observed_flags == set(fields)
        inputs = dict(facts, authority=authority)
        a = package(dict(inputs, mode="authority"), False)
        p = package(dict(inputs, mode="provisional"), False)
        assert a == {"ota_admitted": admitted, "ota_performed": False}
        assert p == {"effect_confirmed": confirmed, "physical_cleanup": False,
                     "selection": "new" if confirmed else "previous",
                     "provisional_prepared": facts["prepared"]}
        grid.append({"input": inputs, "expected_admission": admitted,
                     "observed_admission": a, "expected_confirmation": confirmed,
                     "observed_provisional": p})
    assert sum(r["expected_admission"] for r in grid) == 8
    assert sum(r["expected_confirmation"] for r in grid) == 1
    grid_path = args.workspace / "truth-table.json"
    grid_path.write_text(json.dumps(grid, indent=2, sort_keys=True)+"\n")
    artifact = {
        "review_revision": args.revision, "task": "XPR-TSK-ASIS-D04-04",
        "python": platform.python_version(), "original_input_hashes": input_hashes,
        "replay": replay, "families": dict(Counter(x["family"] for x in fixture)),
        "prior_matrix": {"boundaries": 8, "findings": 6, "authority_obligations": 7,
                         "sem05": matrix["sem05"]},
        "new_independent_contract_cases": {"rows": len(grid), "checks": len(grid)*2,
                                            "sha256": digest(grid_path.read_bytes())},
        "recommendation": "completable_as_synthetic_model_scope_only",
        "residual_outside_scope": ["productive atomicity", "real update authority",
                                    "native Windows and OTA not run",
                                    "unrecovered 350-campaign preimages remain historical"],
        "acceptance_granted": False,
    }
    (args.workspace/"d04-review.json").write_text(json.dumps(artifact, indent=2, sort_keys=True)+"\n")
    print(json.dumps({k:v for k,v in artifact.items() if k!="original_input_hashes"}, indent=2))


if __name__ == "__main__":
    main()
