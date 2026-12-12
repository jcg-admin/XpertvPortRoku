"""Inventario estructural PE y CLR. No carga código en el runtime ni emite literales."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from importlib.metadata import version
import json
from pathlib import Path

import dnfile
from dncil.cil.body.reader import read_method_body_from_bytes
from dncil.clr.token import Token

ROOT = Path(__file__).resolve().parents[1]
FILES = {"Installer": "XuperTV-Instalador.exe", "Bridge": "XuperTV-Puente-PC.exe"}
PRIMITIVES = dict(enumerate("void bool char i1 u1 i2 u2 i4 u4 i8 u8 r4 r8 string".split(), 1))
PRIMITIVES.update({24: "native-int", 25: "native-uint", 28: "object"})


def digest(data):
    return sha256(data).hexdigest()


def fingerprint(value):
    return digest(json.dumps(value, sort_keys=True, separators=(",", ":")).encode())


def identity(row):
    return f"{row.Name}@{row.MajorVersion}.{row.MinorVersion}.{row.BuildNumber}.{row.RevisionNumber}"


class Metadata:
    def __init__(self, pe):
        self.pe = pe
        self.t = pe.net.mdtables
        self.parents = {x.NestedClass.row: x.EnclosingClass.row for x in self.t.NestedClass or []}
        self.owner = {i.row: self.name(c) for c in self.t.TypeDef for i in (*c.FieldList, *c.MethodList)}

    def name(self, row):
        if type(row).__name__ == "ParamRow":
            parent = next(m for m in self.t.MethodDef if any(p.row == row for p in m.ParamList))
            return self.name(parent) + "#" + str(row.Sequence)
        if row in self.parents:
            return self.name(self.parents[row]) + "+" + str(row.TypeName)
        if hasattr(row, "TypeName"):
            return (str(row.TypeNamespace) + "." + str(row.TypeName)).lstrip(".")
        if hasattr(row, "Instantiation"):
            return self.name(row.Method.row) + self.signature(row.Instantiation.value)
        if hasattr(row, "Signature"):
            if not hasattr(row, "Name"):
                return self.signature(row.Signature.value, type_only=True)
            owner = self.owner[row] if row in self.owner else self.name(row.Class.row)
            return owner + "::" + str(row.Name) + self.signature(row.Signature.value)
        raise ValueError(type(row).__name__)

    def signature(self, blob, type_only=False):
        # Subconjunto ECMA-335 II.23.2 observado. Fallar ante formas desconocidas.
        data = iter(blob)

        def number():
            n = next(data)
            if n < 128:
                return n
            if n < 192:
                return ((n & 63) << 8) | next(data)
            if n >= 224:
                raise ValueError("Entero comprimido inválido")
            return ((n & 31) << 24) | (next(data) << 16) | (next(data) << 8) | next(data)

        def read_type():
            kind = next(data)
            if kind in PRIMITIVES:
                return PRIMITIVES[kind]
            if kind in (15, 16, 29, 69):
                return read_type() + {15: "*", 16: "&", 29: "[]", 69: " pinned"}[kind]
            if kind in (31, 32):
                ref = number()
                target = self.t.tables[(2, 1, 27)[ref & 3]][(ref >> 2) - 1]
                return f"mod{kind}({self.name(target)}) " + read_type()
            if kind in (17, 18):
                ref = number()
                table = (2, 1, 27)[ref & 3]
                return self.name(self.t.tables[table][(ref >> 2) - 1])
            if kind in (19, 30):
                return ("!" if kind == 19 else "!!") + str(number())
            if kind == 21:
                return read_type() + "<" + types(number()) + ">"
            raise ValueError(f"Tipo ECMA pendiente {kind}")

        def types(n):
            return ",".join(read_type() for _ in range(n))

        if type_only:
            text = read_type()
        else:
            flags = next(data)
            if flags == 6:
                text = ":" + read_type()
            elif flags in (7, 10):
                text = ("locals" if flags == 7 else "generic") + "<" + types(number()) + ">"
            else:
                generic = ("@" + str(number())) if flags & 16 else ""
                count = number()
                result = read_type()
                text = generic + "(" + types(count) + ")->" + result + (" instance" if flags & 32 else "")
        if next(data, None) is not None:
            raise ValueError("Firma incompleta")
        return text

    def resolve(self, token):
        if token.table == 112:
            return digest(self.pe.net.user_strings.get(token.rid).value.encode("utf-16le", "surrogatepass"))
        return self.name(self.t.tables[token.table][token.rid - 1])

    def inspect_body(self, method):
        record = {"flags": method.struct.Flags, "rva": method.Rva,
                  "parameters": [str(p.row.Name) for p in method.ParamList]}
        if not method.Rva:
            return record
        body = read_method_body_from_bytes(self.pe.get_data(method.Rva))
        positions = {op.offset: i for i, op in enumerate(body.instructions)}
        positions[body.header_size + body.code_size] = len(body.instructions)
        ops, calls, regions = [], Counter(), []
        for op in body.instructions:
            code, value = op.mnemonic, op.operand
            if isinstance(value, Token):
                value = self.resolve(value)
                if code in ("call", "callvirt", "newobj", "ldftn", "ldvirtftn", "jmp"):
                    calls[code, value] += 1
            elif op.opcode.operand_type.name.endswith("BrTarget"):
                value = positions[value]
                code = code.removesuffix(".s")
            elif isinstance(value, list):
                value = [positions[x] for x in value]
            elif value is not None and not isinstance(value, (int, float)):
                value = str(value)
            ops.append((code, value))
        for e in body.exception_handlers:
            bounds = [positions[x + body.header_size] for x in
                      (e.try_start, e.try_end, e.handler_start, e.handler_end)]
            regions.append([e.exception_type, self.resolve(e.catch_type) if e.catch_type else None, bounds])
        locals_sig = (self.signature(self.t.StandAloneSig[body.local_var_sig_tok.rid - 1].Signature.value)
                      if body.local_var_sig_tok else "")
        record.update(bytes=body.code_size, instructions=len(ops), exceptions=regions,
                      body_sha256=digest(body.get_bytes()), normalized=fingerprint([locals_sig, ops, regions]),
                      calls=[[op, target, count] for (op, target), count in sorted(calls.items())])
        return record

    def report(self, data):
        t = self.t
        members = {self.name(m): self.inspect_body(m) for m in t.MethodDef}
        if len(members) != len(t.MethodDef):
            raise ValueError("Firmas ambiguas")
        interfaces = defaultdict(list)
        for i in t.InterfaceImpl or []:
            interfaces[self.name(i.Class.row)].append(self.name(i.Interface.row))
        types = {}
        for c in t.TypeDef:
            types[self.name(c)] = {
                "generated_name": "<" in str(c.TypeName) and str(c.TypeName) != "<Module>",
                "base": self.name(c.Extends.row) if c.Extends.row_index else None,
                "interfaces": interfaces[self.name(c)],
                "fields": [self.name(i.row).split("::", 1)[1] for i in c.FieldList],
                "method_count": len(c.MethodList)}
        edges = [edge for m in members.values() for edge in m.get("calls", [])]
        pe = self.pe
        header = pe.OPTIONAL_HEADER
        return {
            "sha256": digest(data), "size": len(data),
            "pe": {"machine": pe.FILE_HEADER.Machine, "timestamp": pe.FILE_HEADER.TimeDateStamp,
                   "flags": pe.FILE_HEADER.Characteristics, "magic": header.Magic,
                   "subsystem": header.Subsystem, "certificate_bytes": header.DATA_DIRECTORY[4].Size,
                   "sections": {s.Name.rstrip(b"\0").decode(): digest(s.get_data()) for s in pe.sections},
                   "imports": {i.dll.decode(): [x.name.decode() if x.name else x.ordinal for x in i.imports]
                               for i in getattr(pe, "DIRECTORY_ENTRY_IMPORT", [])}},
            "clr": {"assembly": identity(t.Assembly[0]), "mvid": str(t.Module[0].Mvid),
                    "flags": pe.net.struct.Flags, "runtime": pe.net.metadata.struct.Version.rstrip(b"\0").decode(),
                    "entry": self.resolve(Token(pe.net.struct.EntryPointTokenOrRva)),
                    "references": sorted(identity(r) for r in t.AssemblyRef),
                    "tables": {v.name: len(v) for v in t.tables.values()}},
            "resources": {str(r.name): [len(r.data), digest(r.data)] for r in pe.net.resources},
            "types": types,
            "constants": {self.name(c.Parent.row): digest(c.Value.value) for c in t.Constant or []},
            "properties": [self.name(p.Parent.row) + "::" + str(i.row.Name) + self.signature(i.row.Type.value)
                           for p in t.PropertyMap or [] for i in p.PropertyList],
            "events": [str(e.Name) for e in t.Event or []],
            "metrics": {"constructors": sum(str(m.Name) in (".ctor", ".cctor") for m in t.MethodDef),
                        "methods": len(members), "bodies": sum(bool(m.Rva) for m in t.MethodDef),
                        "instructions": sum(m.get("instructions", 0) for m in members.values()),
                        "generated_types": sum(t["generated_name"] for t in types.values()),
                        "exception_regions": sum(len(m.get("exceptions", [])) for m in members.values()),
                        "call_sites": sum(n for _, _, n in edges),
                        "delegate_sites": sum(n for op, _, n in edges if op in ("ldftn", "ldvirtftn")),
                        "event_subscriptions": sum(n for _, target, n in edges if "::add_" in target)},
            "methods": members}


def inspect(path):
    data = path.read_bytes()
    return Metadata(dnfile.dnPE(data=data)).report(data)


def compare(old, new):
    before, after = old["methods"], new["methods"]
    shared = sorted(before.keys() & after.keys())
    return {"removed": sorted(before.keys() - after.keys()), "added": sorted(after.keys() - before.keys()),
            "shared": {k: ("same_bytes" if before[k].get("body_sha256") == after[k].get("body_sha256")
                           and before[k].get("normalized") == after[k].get("normalized")
                           else "same_normalized" if before[k].get("normalized") == after[k].get("normalized")
                           else "changed") for k in shared}}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--candidates", type=Path)
    args = parser.parse_args()
    result = {"tools": {lib: version(lib) for lib in ("dnfile", "dncil", "pefile")},
              "historical": {k: inspect(ROOT / v) for k, v in FILES.items()}}
    if args.candidates:
        result["candidates"] = {k: inspect(args.candidates / (k + ".exe")) for k in FILES}
        result["comparison"] = {k: compare(result["historical"][k], result["candidates"][k]) for k in FILES}
    print(json.dumps(result, ensure_ascii=False, sort_keys=True, indent=2))
