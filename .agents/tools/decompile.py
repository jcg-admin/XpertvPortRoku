"""Recupera C# en custodia local y emite sólo identidades y cobertura."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

import dnfile
from crossbuild import EXPECTED
from managed import ROOT, FILES, Metadata, digest

VERSION = "9.1.0.7988"
PACKAGE = f"ilspycmd.{VERSION}.nupkg"
HASH = "2b5058f5ccc164c33b7aabf1a5eb0cf3d3a6af6c145aaf58efd3ed891443af7c"
PRIVATE = ROOT.parent / ".xpr-private"
SRC = ROOT / "research/ilspy"


def require(ok, message):
    if not ok:
        raise ValueError(message)


def sha(path):
    return digest(path.read_bytes())


def execute(log, *args, output=None):
    with log.open("ab") as err:
        if output:
            with output.open("xb") as out:
                subprocess.run(args, stdout=out, stderr=err, check=True, timeout=120)
        else:
            subprocess.run(args, stdout=err, stderr=err, check=True, timeout=120)


def recover(key):
    os.umask(0o077)
    PRIVATE.mkdir(exist_ok=True)
    require(not PRIVATE.is_symlink(), "Custodia inválida")
    package = PRIVATE / PACKAGE
    if not package.exists():
        url = f"https://api.nuget.org/v3-flatcontainer/ilspycmd/{VERSION}/{PACKAGE}"
        with tempfile.NamedTemporaryFile(dir=PRIVATE) as part:
            subprocess.run(["curl", "-fsSL", url, "-o", part.name], check=True)
            require(sha(Path(part.name)) == HASH, PACKAGE)
            shutil.copyfile(part.name, package)
    require(sha(package) == HASH, PACKAGE)
    sdk = Path(shutil.which("dotnet")).resolve().parent
    compiler = sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll"))
    expected = json.loads((ROOT / "research/runs/managed.json").read_text())["historical"][key]
    binary = ROOT / FILES[key]
    require(sha(binary) == expected["sha256"], "Original incorrecto")
    parent = PRIVATE / ("sha256-" + sha(binary))
    parent.mkdir(exist_ok=True)
    run = Path(tempfile.mkdtemp(prefix="run-", dir=parent))
    log = run / "diagnostics.log"
    with tempfile.TemporaryDirectory(dir=PRIVATE) as work:
        with zipfile.ZipFile(package) as archive:
            archive.extractall(work)
        net48 = Path(os.environ["XPR_NET48"])
        require(sha(net48) == EXPECTED, "Referencias net48")
        with zipfile.ZipFile(net48) as package48:
            for name in package48.namelist():
                if name.startswith("build/.NETFramework/v4.8/") and name.endswith(".dll"):
                    package48.extract(name, work)
        libraries = Path(work) / "build/.NETFramework/v4.8"
        tools = Path(work) / "tools/net8.0/any"
        spy = ["dotnet", tools / "ilspycmd.dll", "--disable-updatecheck"]
        csc = ["dotnet", compiler, "-nologo", "-deterministic+", *("-r:" + str(p) for p in refs)]
        lib = tools / "ICSharpCode.Decompiler.dll"
        execute(log, *csc, "-target:library", "-out:" + str(run / "Fixture.dll"),
                "-resource:" + str(SRC / "Fixture.cs") + ",control.txt", SRC / "Fixture.cs")
        execute(log, *spy, "-p", "-o", run / "control", run / "Fixture.dll")
        source = (run / "control/Counter.cs").read_text()
        markers = ["class Counter", "Counter(int", "int Add()", "int Add(int", "Value {",
                   "delegate int Transform", "throw new ArgumentException", "=>"]
        require(all(m in source for m in markers), "Control sintético")
        require((run / "control/control.txt").read_bytes() == (SRC / "Fixture.cs").read_bytes(), "Recurso")
        types = dnfile.dnPE(str(run / "Fixture.dll")).net.mdtables.TypeDef
        require(any("DisplayClass" in str(t.TypeName) for t in types), "Cierre sintético")
        execute(log, *csc, "-r:" + str(lib), "-out:" + str(tools / "Methods.dll"), SRC / "Methods.cs")
        for suffix in ("runtimeconfig.json", "deps.json"):
            shutil.copyfile(tools / ("ilspycmd." + suffix), tools / ("Methods." + suffix))
        for option, name in [([], "assembly.cs"), (["-il"], "assembly.il")]:
            execute(log, *spy, "-r", libraries, *option, binary, output=run / name)
        model = Metadata(dnfile.dnPE(str(binary)))
        methods = run / "methods"
        methods.mkdir()
        execute(log, "dotnet", tools / "Methods.dll", binary, str(len(model.t.MethodDef)), methods, libraries)
        result = dict(assembly=key, input=sha(binary), package=HASH, references=EXPECTED, library=sha(lib),
                      compiler=sha(compiler), version=VERSION, control=markers + ["DisplayClass", "resource"],
                      csharp=sha(run / "assembly.cs"), diagnostics=sha(log), methods={})
        result["cil"] = sha(run / "assembly.il")
        result["sizes"] = {n: (run / n).stat().st_size for n in ("assembly.cs", "assembly.il", "diagnostics.log")}
        result["inputs"] = {p.name: sha(p) for p in sorted(SRC.glob("*.cs"))}
        result["options"] = ["--disable-updatecheck", "-r net48", "default C#", "-il"]
        result["tool"] = sha(tools / "ilspycmd.dll")
        result["resources"] = []
        for resource in model.pe.net.resources:
            require(isinstance(resource.data, bytes), "Recurso no binario")
            dest = run / ("resource-" + str(len(result["resources"])))
            dest.write_bytes(resource.data)
            result["resources"].append({"name": str(resource.name), "sha256": sha(dest),
                                        "size": dest.stat().st_size})
        for i, m in enumerate(model.t.MethodDef, 1):
            token = f"{0x6000000+i:08x}"
            sig = model.name(m)
            output = methods / (token + ".cs")
            text = output.read_text()
            body = expected["methods"][sig]
            require(model.inspect_body(m)["body_sha256"] == body["body_sha256"], sig)
            shape = ("generated" if "<" in sig.split("(")[0] else
                     "accessor" if str(m.Name).startswith(("get_", "set_")) else
                     "constructor" if str(m.Name).startswith(".") else "method")
            ok = bool(text.strip()) and "{" in text and "ILSpy" not in text and "IL_" not in text
            result["methods"][token] = dict(signature=sig, cil=body["body_sha256"], csharp=sha(output),
                kind=shape, size=output.stat().st_size, represented=ok, status="pending-review" if ok else "inspect-output")
    files = {str(p.relative_to(run)): sha(p) for p in sorted(run.rglob("*")) if p.is_file()}
    (run / "checksums.sha256").write_text("".join(h+"  "+n+"\n" for n,h in files.items()))
    (run / "manifest.json").write_text(json.dumps(dict(run=run.name, files=files, report=result), indent=2))
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("assembly", choices=FILES)
    recover(parser.parse_args().assembly)
