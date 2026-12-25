"""Reejecuta el modelo STA y concilia cada obligación/perfil contra Git."""
import argparse
from collections import Counter
import hashlib
import itertools
import json
from pathlib import Path
import platform
import subprocess
import sys

D05 = ".agents/workspace/bridge-decompilation/runs/w02-as-is-0003/XPR-TSK-ASIS-D05-04"
EXPECTED_FAILURES = {"STA-01", "STA-03", "STA-04", "STA-05", "STA-07"}
MISSING = {"N04", "N06", "N07", "N08"}
PAIRED = {"diagnostic", "optimized"}


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("repo", type=Path)
    cli.add_argument("workspace", type=Path)
    cli.add_argument("--revision", default="ffe20d5aecb298f1431833b6449f534980549509")
    args = cli.parse_args()
    args.workspace.mkdir()
    def git(*parts):
        return subprocess.check_output(["git", "-C", str(args.repo), *parts])
    def raw(path):
        return git("show", f"{args.revision}:{path}")
    def sha(data):
        return hashlib.sha256(data).hexdigest()
    manifesto = json.loads(raw(D05+"/manifest.json"))
    for e in manifesto["entries"]:
        data = raw(D05+"/"+e["path"])
        assert len(data) == e["size"] and sha(data) == e["sha256"]
        if e["path"] in {"fixtures.json", "tests/models.py", "tests/run_cases.py"}:
            p = args.workspace/e["path"]
            p.parent.mkdir(exist_ok=True)
            p.write_bytes(data)
    audit = json.loads(raw(D05+"/evidence.json"))["analysis"]
    objects = [*audit["probes"], *(v["declaration"] for v in audit["profiles"])]
    assert len(objects) == len({x["sha256"] for x in objects}) == 9
    tree = {}
    for item in git("ls-tree", "-z", "-r", args.revision).split(b"\0"):
        if item:
            meta, name = item.split(b"\t",1)
            tree.setdefault(meta.split()[2].decode(), []).append(name.decode())
    pending = {key["sha256"]: key for key in objects}
    locator = "cat-file --batch-all-objects --batch-check"
    rows = git("cat-file", "--batch-all-objects", "--batch-check=%(objecttype) %(objectname) %(objectsize)")
    lengths = {x["bytes"] for x in objects}
    found = {}
    for row in rows.decode().splitlines():
        kind, oid, size = row.split()
        if kind != "blob" or int(size) not in lengths:
            continue
        data = git("cat-file", "blob", oid)
        if (digest := sha(data)) in pending:
            assert len(data) == pending[digest]["bytes"]
            found[digest] = {"blob": oid, "current_paths": tree.get(oid, [])}
    verified_objects = [{**e, **found.get(e["sha256"], {"blob": None, "current_paths": []})}
                        for e in objects]
    evidence = json.loads(raw(D05+"/synthetic-cases.json"))
    rows = evidence["profile_obligations"]
    ids = {(x["obligation"]["id"], x["profile"]["profile"]) for x in rows}
    assert ids == set(itertools.product((f"N{i:02}" for i in range(1,9)), PAIRED))
    assert len(ids) == len(rows) == 16
    assert all(not x["native_closed"] and not x["profile"]["native_executed"] for x in rows)
    assert {x["obligation"]["id"] for x in rows if x["missing_probe"]} == MISSING
    assert all(x["closure_oracle"] and x["native_medium"] for x in rows)
    replays = {}
    for mode, exit_code in (("red", 1), ("green", 0)):
        command = [sys.executable, "-E", "-s", "-B", "tests/run_cases.py", mode]
        p = subprocess.run(command, cwd=args.workspace, capture_output=True, timeout=15)
        assert p.returncode==exit_code and not p.stderr
        (args.workspace/(mode+".json")).write_bytes(p.stdout)
        d=json.loads(p.stdout)
        assert d["results"] == json.loads(raw(f"{D05}/tests/{mode}.json"))["results"]
        failures={x["id"] for x in d["results"] if not x["pass"]}
        assert failures==(EXPECTED_FAILURES if mode=="red" else set())
        replays[mode]={"command":command[1:],"exit":p.returncode,"sha256":sha(p.stdout),
                       "passed":d["passed"],"total":d["total"],"failures":sorted(failures)}
    scope={}
    exec(compile((args.workspace/"tests/models.py").read_bytes(), "<Git model, pure synthetic>", "exec"), scope)
    cases=[]
    for owner, order, terminal in itertools.product(("A","B"), itertools.permutations(("first","second")), ("retire","close")):
        pre=[{"op":"queue","owner":owner,"callback":name} for name in order]
        control=scope["sta"]({"initial_owner":owner,"events":[*pre,{"op":"drain"},{"op":"drain"}]},False)
        events=[*pre,{"op":terminal},{"op":"drain"},{"op":"drain"}]
        negative=scope["sta"]({"initial_owner":owner,"events":events},True)
        green=scope["sta"]({"initial_owner":owner,"events":events},False)
        assert control["effects"]==list(order) and not control["queued"]
        assert green["effects"]==[] and green["retired"]==[owner] and not green["native_closed"]
        assert negative["effects"]==list(order)
        assert green["handles_modelled"]==(0 if terminal=="close" else 1)
        assert negative["handles_modelled"]==(len(order) if terminal=="close" else 1)
        cases.append({"events":events,"terminal":terminal,"control":control,"negative":negative,"green":green})
    exercise=args.workspace/"cross-checks.json"
    exercise.write_text(json.dumps(cases,indent=2,sort_keys=True)+"\n")
    doc={
        "review_revision":args.revision,"task":"XPR-TSK-ASIS-D05-04","python":platform.python_version(),
        "replay":replays,"profile_obligations":[{**x,"native_result":"NOT_RUN"} for x in rows],
        "original_manifests_verified":len(manifesto["entries"]),"identity_locator":locator,
        "objects":verified_objects,"exact_identities_verified":len(found),
        "independent_cross_checks": {"cases":len(cases),"sha256":sha(exercise.read_bytes())},
        "native_closed":False,"acceptance_granted":False,
        "recommendation":"completable_as_model_and_profile_gap_scope_only" if len(found)==9 else "material_scope_partial"
    }
    (args.workspace/"d05-review.json").write_text(json.dumps(doc,indent=2,sort_keys=True)+"\n")
    print(json.dumps({k:v for k,v in doc.items() if k!="profile_obligations"},indent=2))


if __name__ == "__main__":
    main()
