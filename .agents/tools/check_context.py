"""Verifica el enlace CIL/C# y, a petición, la copia privada existente."""
import argparse
from collections import Counter
import json
from pathlib import Path

import dnfile
from decompile import PRIVATE, require, sha
from managed import Metadata, FILES, ROOT
from method_context import context


def verify(key, private):
    report = json.loads((ROOT / ".agents/workspace" / (key.lower() + "-decompilation")
                         / "results/coverage.json").read_text())
    model = Metadata(dnfile.dnPE(str(ROOT / FILES[key])))
    methods = report["methods"]
    require(len(methods) == len(model.t.MethodDef), "Inventario incompleto")
    for i, method in enumerate(model.t.MethodDef, 1):
        token = f"{0x6000000+i:08x}"
        item = methods[token]
        require(model.name(method) == item["signature"], token)
        require(item["cil"] == model.inspect_body(method)["body_sha256"], token)
        require(item["represented"] and item["size"] > 0, token)
    print(key, len(methods), dict(Counter(m["kind"] for m in methods.values())))
    for token in (["0600000e", "06000010"] if key == "Bridge" else ["06000025", "0600002b"]):
        data = context(key, token)
        print(token, "consumidores directos", len(data["callers"]), "B/C", data["BC"])
    if not private:
        return
    parent = PRIVATE / ("sha256-" + report["input"])
    matches = 0
    for path in parent.glob("run-*/manifest.json"):
        record = json.loads(path.read_text())
        if record["report"] != report:
            continue
        folder = path.parent
        require(record["run"] == folder.name, "Identidad de ejecución")
        for name, digest in record["files"].items():
            target = folder / name
            require(target.resolve().is_relative_to(folder.resolve()) and sha(target) == digest, name)
        for name, field in [("assembly.cs", "csharp"), ("assembly.il", "cil"), ("diagnostics.log", "diagnostics")]:
            require(sha(folder / name) == report[field], name)
        for token, item in methods.items():
            require(sha(folder / "methods" / (token + ".cs")) == item["csharp"], token)
        for i, resource in enumerate(report["resources"]):
            require(sha(folder / ("resource-" + str(i))) == resource["sha256"], "Recurso")
        print(key, folder.name, "custodia comprobada")
        matches += 1
    require(matches, "Falta una ejecución local coincidente")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--private", action="store_true")
    args = parser.parse_args()
    for key in FILES:
        verify(key, args.private)
