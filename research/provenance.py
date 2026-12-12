"""Reconstruye desde objetos de Git las entregas y su relación con las fuentes."""
import hashlib
import json
import re
import subprocess
import xml.etree.ElementTree as ET
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

import dnfile

BASE = "d0209804e317fe05762c0e704623d83b21ffddd8"
ROOT = Path(__file__).resolve().parents[1]
NAMES = {
    "ART-001": "XuperTV-Instalador.exe",
    "ART-002": "XuperTV-Puente-PC.exe",
    "ART-003": "XuperTV-v3-fixed.zip",
    "ART-004": "XuperTV-vManguangua-fixed.zip",
}


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def blob(data):
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def tree(rev):
    files = {}
    for row in git("ls-tree", "-rz", rev).split(b"\0"):
        if row:
            head, name = row.decode().split("\t", 1)
            files[name] = head.split()[2]
    return files


def diff(a, b):
    return dict(added=sorted(b.keys() - a.keys()), removed=sorted(a.keys() - b.keys()),
                changed=sorted(k for k in a.keys() & b.keys() if a[k] != b[k]))


def manifest(data):
    attrs = dict(re.findall(rb"(?m)^(major_version|minor_version|build_version)=(\d+)", data))
    return ".".join(attrs[k].decode() for k in (b"major_version", b"minor_version", b"build_version"))


def zip_info(data):
    entries = {}
    with ZipFile(BytesIO(data)) as archive:
        for index, z in enumerate(archive.infolist()):
            if z.filename in entries:
                raise ValueError("Entrada repetida")
            body = archive.read(z)
            entries[z.filename] = dict(index=index, bytes=z.file_size, compressed=z.compress_size,
                                       crc32="%08x" % z.CRC, sha256=sha(body), gitBlob=blob(body),
                                       method=z.compress_type, modified=z.date_time, creator=z.create_system,
                                       mode=z.external_attr, flags=z.flag_bits)
        return dict(version=manifest(archive.read("manifest")), entries=entries,
                    dirEntries=sum(e.is_dir() for e in archive.infolist()), format="ZIP")


def symbols(data):
    result = {}
    with ZipFile(BytesIO(data)) as archive:
        for name in archive.namelist():
            if name.endswith(".xml"):
                node = ET.fromstring(archive.read(name))
                result["xml:" + node.get("name")] = sha(archive.read(name))
            if name.endswith(".brs"):
                code = archive.read(name)
                parts = list(re.finditer(rb"(?im)^\s*(?:function|sub)\s+(\w+)\s*\(", code))
                for i, m in enumerate(parts):
                    end = parts[i+1].start() if i+1 < len(parts) else len(code)
                    key = name + "#" + m[1].decode()
                    if key in result:
                        raise ValueError(key)
                    result[key] = sha(code[m.start():end].strip())
    return result


def assembly(data, packages):
    pe = dnfile.dnPE(data=data)
    tables = pe.net.mdtables
    version = tables.Assembly[0]
    module_id = tables.Module[0].Mvid.value
    offset = data.index(module_id)
    if data.count(module_id) != 1:
        raise ValueError("MVID ambiguo")
    stamp = pe.FILE_HEADER.get_field_absolute_offset("TimeDateStamp")
    masked = bytearray(data)
    masked[stamp:stamp+4] = bytes(4)
    masked[offset:offset+16] = bytes(16)
    resources = []
    for item in pe.net.resources:
        contents = item.data
        with ZipFile(BytesIO(contents)) as z:
            resources.append(dict(name=str(item.name), bytes=len(contents), sha256=sha(contents),
                                  version=manifest(z.read("manifest")),
                                  matches=sorted(k for k, v in packages.items() if v == contents)))
    return dict(format="PE32" if pe.OPTIONAL_HEADER.Magic == 267 else "PE32+",
                machine=hex(pe.FILE_HEADER.Machine), timestamp=pe.FILE_HEADER.TimeDateStamp,
                timestampOffset=stamp, mvidOffset=offset, mvidBytes=module_id.hex(),
                normalizedSha256=sha(masked), certificateBytes=pe.OPTIONAL_HEADER.DATA_DIRECTORY[4].Size,
                strongNameBytes=pe.net.struct.StrongNameSignatureSize,
                assemblyVersion=".".join(str(getattr(version, f)) for f in ("MajorVersion","MinorVersion","BuildNumber","RevisionNumber")),
                refs=sorted(str(r.Name) for r in tables.AssemblyRef),
                resources=resources)


def main():
    if git("rev-parse", "--is-shallow-repository").strip() != b"false":
        raise ValueError("Se requiere el historial completo")
    history = git("rev-list", "--reverse", BASE).decode().splitlines()
    trees = {rev: tree(rev) for rev in history}
    archive_data, binaries, versions, changes, snapshots = {}, {}, {}, [], []
    source_sets, traces, configurations = {}, {}, set()
    previous = {}
    for rev, files in trees.items():
        current = {k: files.get(n) for k, n in NAMES.items()}
        delta = diff(previous, {k: v for k, v in current.items() if v})
        previous = {k: v for k, v in current.items() if v}
        for key, oid in previous.items():
            if oid not in versions:
                data = git("cat-file", "blob", oid)
                versions[oid] = dict(bytes=len(data), sha256=sha(data), firstContent=rev)
                if key in ("ART-003", "ART-004"):
                    archive_data[oid] = data
                    versions[oid].update(zip_info(data))
                else:
                    binaries[oid] = data
        helpers = {p: oid for p, oid in files.items() if "/installer/" in p}
        configurations.update(p for p in files if re.search(r"(?i)(\.csproj|\.sln|\.pdb|/license|^license)(\..*)?$", p))
        roots = [p[:-8] for p in files if p.endswith("/manifest") or p == "manifest"]
        sources = {}
        for root in roots:
            members = {p[len(root):]: oid for p, oid in files.items() if p.startswith(root)
                       and p[len(root):].split("/")[0] in ("manifest", "components", "images", "rsc", "source")}
            key = sha(json.dumps(members, sort_keys=True).encode())
            source_sets[key] = members
            sources[root or "."] = key
        snapshots.append(dict(revision=rev, date=git("show","-s","--format=%cI",rev).decode().strip(),
                              sources=sources, helpers=helpers, artifacts=current))
        if any(delta.values()):
            changes.append(dict(revision=rev, **delta))
    for oid, payload in binaries.items():
        versions[oid].update(assembly(payload, archive_data))
    flat = trees[next(r for r in history if r.startswith("7214d21"))]
    for oid in archive_data:
        content = {name: e["gitBlob"] for name, e in versions[oid]["entries"].items()}
        traces[oid] = {k: diff(content, v) for k, v in source_sets.items() if len(v) > 1}
        # El árbol de 7214d21 también incluye una copia plana en la raíz.
        traces[oid]["flat7214"] = [name for name, digest in content.items()
                                    if flat.get(Path(name).name) != digest]
    left, right = [trees[BASE][NAMES[k]] for k in ("ART-003","ART-004")]
    def compare(a, b):
        aa, bb = (versions[x]["entries"] for x in (a, b))
        return dict(content=diff({k:v["sha256"] for k,v in aa.items()},
                                 {k:v["sha256"] for k,v in bb.items()}),
                    metadataOnly=sorted(k for k in aa.keys() & bb.keys() if aa[k] != bb[k]
                                        and aa[k]["sha256"] == bb[k]["sha256"]),
                    symbols=diff(symbols(archive_data[a]), symbols(archive_data[b])))
    timeline = sorted(archive_data, key=lambda k: versions[k]["version"])
    zip_pairs = {a+".."+b:compare(a,b) for a,b in zip(timeline,timeline[1:])}
    installers = [trees[next(r for r in history if r.startswith(prefix))][NAMES["ART-001"]]
                  for prefix in ("6bcb550", "8656d3b")]
    before, after = (binaries[oid] for oid in installers)
    if versions[installers[0]]["normalizedSha256"] != versions[installers[1]]["normalizedSha256"]:
        raise ValueError("Los instaladores no coinciden al normalizar")
    offsets = [i for i, (x,y) in enumerate(zip(before, after, strict=True)) if x != y]
    if len(offsets) != 18 or len(archive_data) != 5 or len(binaries) != 11:
        raise ValueError("Las cantidades del historial no coinciden")
    for key, name in NAMES.items():
        if sha((ROOT/name).read_bytes()) != versions[trees[BASE][name]]["sha256"]:
            raise ValueError("Cambió el original " + key)
    for oid in archive_data:
        exact = {k for k, v in traces[oid].items() if k != "flat7214" and not any(v.values())}
        versions[oid]["exactSourceTrees"] = [s["revision"] for s in snapshots
                                               if exact.intersection(s["sources"].values())]
        if not exact:
            raise ValueError("Faltan fuentes correspondientes a " + oid)
    summary = dict(base=BASE, names=NAMES, history=snapshots, changes=changes, blobs=versions,
                   buildFiles=sorted(configurations), sourceSets=source_sets, archiveToSources=traces,
                   consecutiveZips=zip_pairs, v3ToManguangua=compare(left,right),
                   installer49=dict(blobs=installers, differingOffsets=offsets))
    print(json.dumps(summary, indent=2, sort_keys=True, ensure_ascii=False))


if __name__ == "__main__":
    main()
