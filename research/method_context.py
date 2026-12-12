"""Consulta una identidad completa sin imprimir C# ni literales recuperados."""
import argparse
import json
from pathlib import Path

from managed import FILES, ROOT, digest


def context(key, token):
    directory = ROOT / ".agents/workspace" / (key.lower() + "-decompilation")
    report = json.loads((directory / "results/coverage.json").read_text())
    history = json.loads((ROOT / "research/runs/managed.json").read_text())["historical"][key]
    if digest((ROOT / FILES[key]).read_bytes()) != report["input"] or history["sha256"] != report["input"]:
        raise ValueError("Identidad histórica incorrecta")
    item = report["methods"][token]
    signature = item["signature"]
    methods = history["methods"]
    method = methods[signature]
    if item["cil"] != method["body_sha256"]:
        raise ValueError("Cuerpo distinto")
    calls = [k for k, v in methods.items() if any(target == signature for _, target, _ in v["calls"])]
    matrix = json.loads((ROOT / "research/runs/exec02/matrix.json").read_text())
    comparisons = matrix["assemblies"][key]
    return dict(assembly=key, sha256=report["input"], token=token, representation=item,
                body=method, callers=calls, references=history["clr"], resources=history["resources"],
                AB=comparisons["AB"]["shared"].get(signature, "unmatched"),
                BC=comparisons["BC"]["shared"].get(signature, "unmatched"),
                candidate=matrix["C"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("assembly", choices=FILES)
    parser.add_argument("token")
    args = parser.parse_args()
    print(json.dumps(context(args.assembly, args.token), indent=2))
