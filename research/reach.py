"""WS01. Contrasta el inventario histórico con nombres completos y despacho virtual."""
from pathlib import Path
import os
import re
import shutil
import subprocess
import tempfile

BASE = "d0209804e317fe05762c0e704623d83b21ffddd8"
ROOT = Path(__file__).resolve().parents[1]
APP = "XuperTV Roku vmanguangua fixed/"


def read(path):
    return subprocess.check_output(["git", "show", BASE + ":" + path], cwd=ROOT, text=True)


def dispatch(src):
    # Sólo se compila el modelo de datos, sin formularios, red ni EXE históricos.
    model = src[src.index("public class RokuDevice"):src.index("public class MainForm")]
    code = model + """
class Example {
    static void Main() {
        foreach(bool value in new[]{false,true}) {
            object device = new RokuDevice { FriendlyName="A", ModelName="B", Ip="C", DevEnabled=value };
            System.Console.WriteLine(System.Convert.ToString(device));
        }
    }
}
"""
    runtime = Path(shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet").resolve()
    compiler = runtime.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = runtime.parent / "packs/Microsoft.NETCore.App.Ref"
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "Example.cs").write_text(code)
        Path(tmp, "Example.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App",'
            '"version":"8.0.0"}}}')
        env = dict(os.environ, TMPDIR=tmp, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        subprocess.run([runtime, compiler, "-nologo", "-out:Example.dll",
                        *("-r:" + str(lib) for lib in refs.glob("8.*/ref/net8.0/*.dll")),
                        "Example.cs"], cwd=tmp, env=env, check=True, timeout=30)
        actual = subprocess.check_output([runtime, "Example.dll"], cwd=tmp, env=env,
                                         text=True, timeout=10).splitlines()
        if actual != ["A (B) - C [Dev OFF]", "A (B) - C [Dev ON]"]:
            raise AssertionError(actual)


def main():
    table = [row.split("\t") for row in read("research/runs/structure.tsv").splitlines()[1:]]
    files = {path: read(APP + path) for path, _, _, kind, _ in table
             if kind == "file" and path.endswith((".brs", ".xml", ".cs", ".py"))}
    findings = []
    for path, line, _, kind, name in table:
        if kind != "no-static-caller":
            continue
        suffixes = (".brs", ".xml") if path.endswith(".brs") else (Path(path).suffix,)
        pattern = re.compile(r"\b" + re.escape(name) + r"\b", re.I if ".brs" in suffixes else 0)
        if not pattern.search(files[path].splitlines()[int(line) - 1]):
            raise AssertionError((name, path))
        matches = [(file, n, text) for file, body in files.items() if file.endswith(suffixes)
                   for n, text in enumerate(body.splitlines(), 1)
                   if (file, n) != (path, int(line)) and pattern.search(text)]
        decision = "sin referencia literal"
        evidence = "-"
        if name == "ToString":
            dispatch(files[path])
            decision = "despacho virtual comprobado"
            evidence = "Convert.ToString(object) OFF y ON, ComboBox posible L588"
        elif name == "Q":
            if len(matches) != 1 or '" q="' not in matches[0][2]:
                raise AssertionError(name)
            decision = "solo texto de diagnóstico"
            evidence = f"{matches[0][0]}:{matches[0][1]}"
        elif matches:
            raise AssertionError((name, len(matches)))
        findings.append((path, line, name, len(matches), decision, evidence))
    if len(findings) != 29:
        raise AssertionError(len(findings))
    print("archivo", "línea", "rutina", "coincidencias", "clasificación", "evidencia", sep="\t")
    for row in findings:
        print(*row, sep="\t")


if __name__ == "__main__":
    main()
