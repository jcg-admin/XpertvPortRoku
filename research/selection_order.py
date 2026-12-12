"""Entrega respuestas de actualización fuera de orden con transporte y UI simulados."""
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from installer import HARNESS, ROOT, SOURCE

BASE = "5650277f8bdb12a88536b7eaa0b4b86912c12211"
MAIN = r"""
    static List<Action> ui = new();
    static readonly int EmbeddedBuildVersion = 50;
    void Download(int build, char marker) {
        Reply(200,"build_version=" + build);
        Reply(200,"PK" + new string(marker,100001));
        CheckGitHubUpdate(false);
    }
    static int Main() {
        var a = new Fixture();
        a.Download(51, 'a');
        a.SelectFile("manual.zip");
        ui[0](); ui.Clear();
        Test("selección posterior", a.customZipPath == "manual.zip");
        a.Download(52, 'b');
        a.SelectFile(null);
        ui[0](); ui.Clear();
        Test("volver al integrado", a.customZipPath == null);
        a.Download(53, 'c');
        a.Download(54, 'd');
        ui[1](); ui[0](); ui.Clear();
        Test("orden inverso", File.ReadAllBytes(a.customZipPath)[2]=='d');
        a.Download(55, 'e');
        a.Download(55, 'f');
        ui[0]();
        Test("misma versión pendiente", File.ReadAllBytes(a.customZipPath)[2]=='d');
        ui[1](); ui.Clear();
        Test("misma versión final", File.ReadAllBytes(a.customZipPath)[2]=='f');
        a.Download(56, 'g');
        a.StartInstall();
        ui[0](); ui.Clear();
        Test("instantánea de instalación", File.ReadAllBytes(a.customZipPath)[2]=='f');
        a.CheckGitHubUpdateWithError();
        a.SelectFile("manual2.zip");
        ui[0]();
        Test("aviso obsoleto", !a.output.Contains("Error consultando"));
        return errors;
    }
    void CheckGitHubUpdateWithError() { Reply(503); CheckGitHubUpdate(true); }
}
"""


def fixture(source):
    code = HARNESS.split("    static int Main")[0].replace("=> action();", "=> ui.Add(action);")
    start = source.index("        private void CheckGitHubUpdate(")
    end = source.index("\n        }", start)+10
    if "packageEpoch" in source:
        start = source.index("        private long packageEpoch")
        for target in ("customZipPath = dlg.FileName;", "customZipPath = null;", "string pkgName;"):
            if "packageEpoch++;\n" + (" " * {"customZipPath = dlg.FileName;":20,
                    "customZipPath = null;":16, "string pkgName;":12}[target]) + target not in source:
                raise ValueError(target)
        code += "void SelectFile(string name){packageEpoch++; customZipPath=name;} void StartInstall(){packageEpoch++;}"
    else:
        code += "void SelectFile(string name){customZipPath=name;} void StartInstall(){}"
    return code + source[start:end] + MAIN


def run(source):
    sdk = Path(shutil.which("dotnet")).resolve().parent
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp)
        (p/"Probe.cs").write_text(fixture(source))
        (p/"Probe.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        subprocess.run([sdk/"dotnet", sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nowarn:0414,0649",
                        *("-r:"+str(lib) for lib in (sdk/"packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll")),
                        "-out:Probe.dll", "Probe.cs"], cwd=p, check=True, timeout=30)
        result = subprocess.run([sdk/"dotnet", "Probe.dll"], cwd=p, env=dict(os.environ, TMPDIR=tmp),
                                text=True, stdout=subprocess.PIPE, timeout=15)
        print(result.stdout, end="")
        if result.returncode != result.stdout.count("ok=False") or len(result.stdout.splitlines()) != 7:
            raise ValueError("Ejecución incompleta")
        return result.returncode


if __name__ == "__main__":
    print(BASE)
    old = run(subprocess.check_output(["git", "show", BASE+":"+str(SOURCE)], cwd=ROOT, text=True))
    print("Actual")
    new = run((ROOT/SOURCE).read_text())
    if (old, new) != (6, 0):
        raise AssertionError((old, new))
