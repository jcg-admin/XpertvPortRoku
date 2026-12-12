"""Construye y conserva paquetes experimentales desde un checkout limpio."""
import argparse
import hashlib
import importlib.metadata
import json
import os
import platform
import shutil
import subprocess
import sys
import tempfile
import zipfile
import xml.etree.ElementTree as ET
import zlib
from pathlib import Path

import dnfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "research"))
from packages import CHANNEL, REFERENCES, build, inventory, members
from crossbuild import EXPECTED
import verify

PROFILE = json.loads((ROOT / "build/profile.json").read_text())
ZIP = "Channel.zip"
NAMES = (ZIP, *REFERENCES, "Bridge.exe", "Installer.exe")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def run(*args, cwd=ROOT):
    return subprocess.check_output(args, cwd=cwd, timeout=120).decode().strip()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def describe(data):
    return {"bytes": len(data), "sha256": sha(data)}


def write(path, value):
    path.write_bytes((json.dumps(value, indent=2, sort_keys=True, ensure_ascii=False) + "\n").encode())


def pin():
    require(not run("git", "status", "--porcelain", "--untracked-files=all"),
            "Se requiere un checkout limpio. No se construirá desde archivos no confirmados.")
    return run("git", "rev-parse", "HEAD")


def stage(app, revision):
    # Leer blobs evita conversiones CRLF y archivos locales ignorados.
    prefix = CHANNEL.name + "/"
    sources = {}
    for name in run("git", "ls-tree", "-r", "--name-only", revision, "--", CHANNEL.name).splitlines():
        data = subprocess.check_output(["git", "show", revision + ":" + name], cwd=ROOT)
        sources[name] = describe(data)
        target = app / name.removeprefix(prefix)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    version = PROFILE["version"]
    major, minor, number = version.split(".")
    stamp = f"Experimental {version} {revision[:12]}"
    manifest = app / "manifest"
    updates = {"title": "XpertvPortRoku EXP", "subtitle": stamp, "major_version": major,
               "minor_version": minor, "build_version": number}
    lines = []
    for line in manifest.read_text().splitlines():
        key = line.partition("=")[0]
        lines.append(key + "=" + updates.pop(key) if key in updates else line)
    require(not updates, "Faltan campos en manifest")
    manifest.write_bytes(("\n".join(lines) + "\n").encode())
    for filename in ("HomeScreen.xml", "SettingsScreen.xml"):
        path = app / "components" / filename
        data = path.read_bytes()
        require(data.count(b"v49") == 1, "Revisar la etiqueta histórica de " + filename)
        path.write_bytes(data.replace(b"v49", ("EXP v" + number).encode()))
    for name, old, new in (
        ("Bridge", b"v47 Edici", stamp.encode() + b" Edici"),
        ("Installer", b'XuperTV - "', b'XuperTV EXP - "'),
    ):
        path = app / "installer" / ("XuperTv" + name + ".cs")
        data = path.read_bytes()
        require(data.count(old) == 1, "Revisar la etiqueta de " + name)
        path.write_bytes(data.replace(old, new))
    return sources


def inspect_pe(path, version, channel):
    data = path.read_bytes()
    label = "Experimental " + version if path.stem == "Bridge" else "XuperTV EXP - "
    require(label.encode("utf-16le") in data, "Etiqueta de ventana incorrecta")
    pe = dnfile.dnPE(data=data)
    require(pe.net is not None, path.name)
    tables = pe.net.mdtables
    token = pe.net.struct.EntryPointTokenOrRva
    require(token >> 24 == 6 and token & 0xffffff, "Punto de entrada CLR")
    method = tables.MethodDef.rows[(token & 0xffffff) - 1]
    require(str(method.Name) == "Main" and method.Rva, "Falta Main")
    assembly, = tables.Assembly
    actual = ".".join(str(getattr(assembly, k)) for k in ("MajorVersion", "MinorVersion", "BuildNumber"))
    require(actual == version and str(assembly.Name) == path.stem, "Identidad incorrecta")
    result = {"entry": str(method.Name), "token": hex(token), "version": actual,
              "references": sorted(str(a.Name) for a in tables.AssemblyRef),
              "methods": len(tables.MethodDef.rows)}
    if path.stem == "Installer":
        resource, = pe.net.resources
        require(str(resource.name) == REFERENCES[0] and resource.data == channel,
                "El instalador no contiene el canal candidato")
        result["resource"] = {"name": str(resource.name), **describe(resource.data)}
    else:
        require(not pe.net.resources, "Recurso no previsto en el puente")
    return result


def inspect_outputs(folder, version):
    channel = (folder / ZIP).read_bytes()
    for alias in REFERENCES:
        require((folder / alias).read_bytes() == channel, "Alias distinto: " + alias)
    entries = inventory(folder / ZIP)
    with zipfile.ZipFile(folder / ZIP) as package:
        require(package.testzip() is None, "CRC")
        fields = dict(s.split("=", 1) for s in package.read("manifest").decode().splitlines() if "=" in s)
        require(".".join(fields[k + "_version"] for k in ("major", "minor", "build")) == version,
                "Versión de canal inesperada")
        require(all(i.date_time == (1980, 1, 1, 0, 0, 0) and not i.is_dir()
                    and i.compress_type == zipfile.ZIP_DEFLATED for i in package.infolist()), "Metadatos ZIP")
    return {name: inspect_pe(folder / name, version, channel) for name in NAMES if name.endswith(".exe")}, entries


def compile_forms(app, out, configuration, revision):
    sdk = Path(shutil.which("dotnet") or "dotnet").resolve()
    compiler = sdk.parent / "sdk" / PROFILE["sdk"] / "Roslyn/bincore/csc.dll"
    for line in (ROOT / "build/toolchain/compiler.sha256").read_text().splitlines():
        digest, name = line.split()
        require(sha((sdk.parent / name).read_bytes()) == digest, "Compilador alterado")
    refs = Path(os.environ["XPR_NET48"])
    require(sha(refs.read_bytes()) == EXPECTED, "Huella incorrecta de las referencias")
    work = app.parent
    info = work / "Version.cs"
    info.write_text('using System.Reflection;\n[assembly: AssemblyVersion("' + PROFILE["version"] +
                    '.0")]\n[assembly: AssemblyInformationalVersion("' + PROFILE["version"] +
                    '-experimental+' + revision + '")]\n')
    with zipfile.ZipFile(refs) as package:
        for name in ("Bridge", "Installer"):
            libraries = PROFILE["shared"] + PROFILE[name]
            for lib in libraries:
                (work / (lib + ".dll")).write_bytes(package.read("build/.NETFramework/v4.8/" + lib + ".dll"))
            args = [sdk, compiler, *PROFILE["options"], PROFILE["profiles"][configuration],
                    "-out:" + name + ".exe", *("-r:" + lib + ".dll" for lib in libraries)]
            if name == "Installer":
                shutil.copyfile(out / ZIP, work / ZIP)
                args.append("-resource:" + ZIP + "," + REFERENCES[0])
            source = "XuperTv" + name + ".cs"
            shutil.copyfile(app / "installer" / source, work / source)
            subprocess.run([*args, "Version.cs", source], cwd=work, check=True, timeout=90)
            shutil.copyfile(work / (name + ".exe"), out / (name + ".exe"))
    return {"csc": describe(compiler.read_bytes()), "referencePackage": EXPECTED,
            "assemblyAttributes": describe(info.read_bytes())}


def generate(out, app, rev, config):
    sources = stage(app, rev)
    bsc = os.getenv("BSC") or shutil.which("bsc") or ROOT.parent / ".roku-tools/node_modules/.bin/bsc"
    require(run(bsc, "--version") == PROFILE["bsc"], "Versión de bsc")
    subprocess.run([bsc, "--createPackage", "false", "--copyToStaging", "false"],
                   cwd=app, timeout=90, check=True)
    verify.APP = app
    for check in ("xml", "structure", "resources"):
        verify.inspect(check)
    build(app, out / ZIP)
    for alias in REFERENCES:
        shutil.copyfile(out / ZIP, out / alias)
    compile_info = compile_forms(app, out, config, rev)
    pe, entries = inspect_outputs(out, PROFILE["version"])
    with zipfile.ZipFile(out / ZIP) as package:
        for task in ("TsAudioProxy", "VodDurTask"):
            stem = "components/Tasks/" + task
            node = ET.fromstring(package.read(stem + ".xml"))
            require(node.get("name") == task and node.get("extends") == "Task"
                    and "pkg:/" + stem + ".brs" in {s.get("uri") for s in node.findall("script")}
                    and package.read(stem + ".brs").strip(), "Tarea incompleta: " + task)
    require(entries == {n: (len(b), sha(b)) for n, b in members(app)}, "Contenido inesperado")
    changes = {}
    for filename in REFERENCES:
        original = inventory(ROOT / filename)
        changes[filename] = sorted(n for n in set(entries) | set(original) if entries.get(n) != original.get(n))
    artifacts = {name: describe((out / name).read_bytes()) for name in NAMES}
    deps = sorted(set().union(*(v["references"] for v in pe.values())))
    write(out / "sbom.cdx.json", {"bomFormat": "CycloneDX", "specVersion": "1.5", "version": 1,
          "components": [{"type": "library", "name": n} for n in deps] +
          [{"type": "application", "name": n, "version": PROFILE["version"],
            "hashes": [{"alg": "SHA-256", "content": artifacts[n]["sha256"]}]}
           for n in (ZIP, "Installer.exe", "Bridge.exe")] +
          [{"type": "application", "name": "FFmpeg"}, {"type": "operating-system", "name": "Roku OS"}]})
    write(out / "validation-report.json", {"passed": ["bsc", "xml", "structure", "resources", "crc",
          "sourceEntries", "aliases", "versions", "entrypoints", "embeddedBytes", "windowLabels"],
          "managed": pe, "historicalDifferences": changes, "zipEntries": entries})
    require(pin() == rev, "La revisión cambió durante la construcción")
    write(out / "build-manifest.json", {
        "id": rev + "-" + config, "revision": rev, "tree": run("git", "rev-parse", "HEAD^{tree}"),
        "dirty": False, "sources": sources, "configuration": config, "profile": PROFILE,
        "tools": {**compile_info, "python": platform.python_version(), "platform": platform.system(),
                  "zlib": zlib.ZLIB_RUNTIME_VERSION, "dnfile": importlib.metadata.version("dnfile"),
                  "node": run("node", "--version"), "ffmpeg": run("ffmpeg", "-version").splitlines()[0]},
        "artifacts": artifacts, "aliases": {n: ZIP for n in REFERENCES},
        "evidence": {n: describe((out / n).read_bytes()) for n in ("sbom.cdx.json", "validation-report.json")},
        "level": "N3", "limits": ["experimental", "unsigned", "no-device", "no-ota", "not-for-release"]})
    (out / "checksums.sha256").write_bytes("".join(
        sha(f.read_bytes()) + "  " + f.name + "\n" for f in sorted(out.iterdir())).encode())


def validate(folder):
    files = {*NAMES, "build-manifest.json", "validation-report.json", "sbom.cdx.json"}
    require({p.name for p in folder.iterdir()} == files | {"checksums.sha256"}, "Inventario incompleto")
    require(all(p.is_file() and not p.is_symlink() for p in folder.iterdir()), "Entrada irregular")
    expected = "".join(sha((folder / n).read_bytes()) + "  " + n + "\n" for n in sorted(files))
    require((folder / "checksums.sha256").read_bytes() == expected.encode(), "Huellas incorrectas")
    record = json.loads((folder / "build-manifest.json").read_text())
    require(set(record["evidence"]) == {"validation-report.json", "sbom.cdx.json"}, "Falta evidencia")
    require(record["id"] == record["revision"] + "-" + record["configuration"], "ID inconsistente")
    for name, identity in {**record["artifacts"], **record["evidence"]}.items():
        require(Path(name).name == name and describe((folder / name).read_bytes()) == identity, name)
    require(set(record["artifacts"]) == set(NAMES), "Artefactos incompletos")
    pe, entries = inspect_outputs(folder, record["profile"]["version"])
    report = json.loads((folder / "validation-report.json").read_text())
    require(report["managed"] == pe and report["zipEntries"] == {k: list(v) for k, v in entries.items()},
            "Informe desactualizado")
    return record


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=PROFILE["profiles"], default="optimized")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--check", type=Path)
    parser.add_argument("--compare", nargs=2, type=Path)
    args = parser.parse_args()
    if args.check:
        print(validate(args.check)["id"])
        return
    if args.compare:
        first, second = args.compare
        require(not first.samefile(second), "Usar dos directorios distintos")
        left, right = map(validate, args.compare)
        require(left["id"] == right["id"], "Revisiones o perfiles distintos")
        matches = {n: (first / n).read_bytes() == (second / n).read_bytes() for n in NAMES}
        print(json.dumps({"id": left["id"], "identical": matches, "artifacts": left["artifacts"]}, indent=2))
        require(all(matches.values()), "Diferencias binarias")
        return
    rev = pin()
    target = (args.output or ROOT / "dist/experimental" / (rev + "-" + args.profile)).resolve()
    require(not target.exists(), "El destino ya existe")
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        scratch = Path(tmp)
        out = scratch / "publish"
        out.mkdir()
        generate(out, scratch / "channel", rev, args.profile)
        validate(out)
        out.rename(target)
    print(target)


if __name__ == "__main__":
    main()
