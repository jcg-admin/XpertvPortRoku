"""Cruza lectura funcional, aristas CIL y la matriz de tres líneas base."""
import argparse
from collections import Counter, defaultdict
import json
import re

import dnfile
from dncil.cil.body.reader import read_method_body_from_bytes

import bridge_roles
import installer_roles
from managed import ROOT, FILES, Metadata
from method_context import context

RUN = ROOT / "research/runs/exec04"
# Vincular contratos ejecutados en C. No se ejecutan originales ni derivados.
TESTS = {
    "Bridge": {10: "session_stop", 12: "differential", 14: "selector", 17: "session_stop", 16: "session", 20: "session", 21: "session",
               22: "partial", 30: "../exec03/pipes_encoder_after"},
    "Installer": {31: "qualification", 38: "differential", 50: "differential", 77: "device", 33: "selection",
                  37: "qualification", 43: "qualification",
                  65: "selection"}}
RESOURCES = re.compile(r"Stream|Socket|Tcp|Process|Thread|File|Directory|WaitHandle|WebRequest|WebResponse|Monitor|Event|Timer")


def analyze(key, roles):
    index = ROOT / ".agents/workspace" / (key.lower()+"-decompilation") / "results/coverage.json"
    report = json.loads(index.read_text())
    baseline = json.loads((RUN / "baseline.json").read_text())["assemblies"][key]
    current = json.loads((RUN / "current.json").read_text())["assemblies"][key]
    changes = {
        "Bridge": {10:"Parada identificada por SID si está disponible", 16:"Comprueba propietario después de leer y responde 503 si no hay datos",
                   17:"Rechaza SID retirado dentro del monitor", 22:"Exige lectura y cabecera completas"},
        "Installer": {19:"Invalida consultas al cerrar", 32:"Cambia generación al seleccionar",33:"Vigencia por consulta",
                      60:"Separa descarga y selección",65:"Guarda sólo la descarga vigente",77:"Verifica campos antes de guardar",
                      41:"Invalida consultas previas al tomar el paquete"}
    }
    model = Metadata(dnfile.dnPE(str(ROOT / FILES[key])))
    methods = json.loads((ROOT / "research/runs/managed.json").read_text())["historical"][key]["methods"]
    records = {}
    consumers = defaultdict(list)
    stats = defaultdict(Counter)
    if set(roles) != set(range(1, len(model.t.MethodDef)+1)):
        raise ValueError(key)
    for name, body in methods.items():
        for opcode, target, count in body["calls"]:
            if target in methods:
                consumers[target].append([name, opcode, count])
    for rid, row in enumerate(model.t.MethodDef, 1):
        token = f"{0x6000000+rid:08x}"
        identity = report["methods"][token]
        name = model.name(row)
        method = methods[name]
        if name != identity["signature"] or model.inspect_body(row)["body_sha256"] != identity["cil"]:
            raise ValueError(token)
        responsibility, group, difference, level = roles[rid]
        raw = read_method_body_from_bytes(model.pe.get_data(row.Rva))
        fields = defaultdict(set)
        tests = Counter()
        for ins in raw.instructions:
            op = ins.mnemonic
            if op in ("ldfld", "ldsfld", "ldflda", "ldsflda", "stfld", "stsfld"):
                mode = "address" if op.endswith("a") else "read" if op.startswith("ld") else "write"
                fields[mode].add(model.resolve(ins.operand))
            if ins.opcode.flow_control.name == "Cond_Branch" or op in ("throw", "rethrow"):
                tests[op] += 1
        contract = TESTS[key].get(rid)
        if contract:
            evidence = (RUN / (contract+".log")).resolve()
            if not evidence.stat().st_size or not context(key, token)["body"]:
                raise ValueError(token)
            contract = str(evidence.relative_to(ROOT))
        if key == "Bridge" and rid == 22:
            level = 5  # La prueba nueva discrimina la lectura parcial.
        level = 6 if contract and level == 5 else level
        stats[group][level] += 1
        records[token] = dict(signature=name, kind=identity["kind"], cil=identity["cil"],
            responsibility=responsibility, group=group, disposition_5650277=difference, level=level, delta_8d59c27=changes[key].get(rid),
            current_BC=current["BC"]["shared"].get(name,"unmatched"),
            parameters=method["parameters"], fields={k:sorted(v) for k,v in fields.items()},
            conditions=tests, exceptions=method["exceptions"], callers=consumers[name],
            calls=method["calls"], resource_calls=[i for i, (_,target,_) in enumerate(method["calls"])
                                                   if RESOURCES.search(target.split("::")[0])],
            contract_C=contract, AB=baseline["AB"]["shared"].get(name,"unmatched"),
            BC=baseline["BC"]["shared"].get(name,"unmatched"))
    return dict(input=report["input"], representation=report["csharp"], groups=stats, methods=records)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--method", nargs=2, metavar=("ASSEMBLY","TOKEN"))
    args = parser.parse_args()
    if args.method:
        key, token = args.method
        detail = context(key, token)
        report = json.loads((RUN / "semantics.json").read_text())[key]
        row = report["methods"][token]
        if row["cil"] != detail["body"]["body_sha256"] or report["input"] != detail["sha256"]:
            raise ValueError("Identidad incorrecta")
        print(json.dumps(dict(assembly=key, sha256=report["input"], token=token,
                              csharp=detail["representation"]["csharp"], **row), indent=2, ensure_ascii=False))
        raise SystemExit(0)
    data = {k:analyze(k, roles) for k, roles in (("Bridge",bridge_roles.ROLES),("Installer",installer_roles.ROLES))}
    print(json.dumps(data, sort_keys=True, indent=2, ensure_ascii=False))
