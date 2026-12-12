"""Compara las fuentes históricas recompiladas, originales y candidatos."""
import json
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

import candidates as c
import managed

BASE = "69e04d3ae9c519274817bb598262a2339b47e17e"


def historical(name):
    return subprocess.check_output(["git", "show", BASE + ":" + name], cwd=c.ROOT)


def reconcile(folder):
    record = c.validate(folder)
    result = {"A": BASE, "C": record["id"], "assemblies": {}}
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        app = work / "app"
        (app / "installer").mkdir(parents=True)
        out = work / "out"
        out.mkdir()
        (out / c.ZIP).write_bytes(historical(c.REFERENCES[0]))
        for key in managed.FILES:
            source = "installer/XuperTv" + key + ".cs"
            (app / source).write_bytes(historical(c.CHANNEL.name + "/" + source))
        c.compile_forms(app, out, record["configuration"], BASE)
        for key, original in managed.FILES.items():
            name = key + ".exe"
            paths = {"A": out / name, "B": c.ROOT / original, "C": folder / name}
            reports = {k: managed.inspect(p) for k, p in paths.items()}
            entry = {"sha256": {k: c.sha(p.read_bytes()) for k, p in paths.items()}}
            for pair in ("AB", "AC", "BC"):
                diff = managed.compare(*(reports[k] for k in pair))
                diff["counts"] = dict(Counter(diff["shared"].values()),
                                      added=len(diff["added"]), removed=len(diff["removed"]))
                entry[pair] = diff
            result["assemblies"][key] = entry
    return result


if __name__ == "__main__":
    print(json.dumps(reconcile(Path(sys.argv[1])), sort_keys=True, indent=2))
