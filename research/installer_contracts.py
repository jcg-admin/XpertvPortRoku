"""Contratos aislados del instalador. Todos los transportes son dobles en memoria."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import dnfile
from installer import HARNESS, ROOT, SOURCE

BASE = "497e95b4f834b026110015219031afe35a325976"
ID = "977f4dad21ab4b706a2e883cf3ead0f6d82cc866-optimized"
ZIP = "XuperTV-v3-fixed.zip"
RUN = ROOT / "research/runs"


def inventory():
    historical = json.loads((RUN / "managed.json").read_text())["historical"]["Installer"]
    comparison = json.loads((RUN / "exec02/matrix.json").read_text())["assemblies"]["Installer"]["BC"]
    roles = {
        "inicio": "Main .cctor .ctor",
        "interfaz": "InitializeUi CreateButton CreateCard CreateStepBadge CreateTextBox Log SetBusy",
        "configuración": "ConfigPath SaveConfig LoadSavedConfig",
        "paquete": "GetPackageBytes HasEmbeddedZip BtnBrowseZip_Click",
        "actualización": "CheckGitHubUpdate",
        "detección": "QueryDeviceInfo DiscoverRokus BtnScan_Click GetLocalSubnets GetXmlTag ShowDeviceInfo",
        "prueba": "BtnTest_Click TestDigestAuth",
        "autenticación": "BuildDigestHeader GetDigestChallenge Md5Hex ParseDigestParam",
        "instalación": "BtnInstall_Click PostPluginInstall ExtractRokuInstallResult FinishInstallError",
        "lanzamiento": "BtnLaunch_Click",
    }
    groups = {name: key for key, names in roles.items() for name in names.split()}
    if len(historical["methods"]) != 88:
        raise ValueError("Cambió la línea B")
    for name, data in historical["methods"].items():
        owner, signature = name.split("::", 1)
        key = signature.partition("(")[0]
        if owner.endswith(".RokuDevice"):
            group = "modelo"
        elif "+" in owner and key == ".ctor":
            group = "cierre-léxico"
        else:
            group = groups[re.sub(r"^<(.*)>b__.*$", r"\1", key)]
        state = "sin-par" if name in comparison["removed"] else comparison["shared"][name]
        print(group, name.split("(")[0], hex(data["rva"]), state, sep="\t")
    return historical


MAIN = r"""
    public class Entry { public string Text = ""; }
    Entry txtIp = new(), txtUser = new();
    static int Main(string[] args) {
        var f = new Fixture();
        string name;
        string chosen = "elección.zip";
        byte[] embedded = File.ReadAllBytes("input.zip");
        bool present = args[0] != "0";
        Test("versión-" + args[0], EmbeddedBuildVersion == int.Parse(args[0]) && f.HasEmbeddedZip() == present);
        f.customZipPath = null;
        byte[] first = f.GetPackageBytes(out name);
        Test("inicial", present ? name == EmbeddedZipResourceName && first.SequenceEqual(embedded)
            : first == null && name == null);
        byte[] local = File.ReadAllBytes("external.zip");
        File.WriteAllBytes(EmbeddedZipResourceName, local);
        Test("prioridad", f.GetPackageBytes(out name).SequenceEqual(present ? embedded : local));
        File.WriteAllBytes(chosen, local);
        f.customZipPath = chosen;
        Test("externo", f.GetPackageBytes(out name).SequenceEqual(local) && name == chosen);
        File.Delete(chosen);
        Test("externo-desaparecido-respaldo", f.GetPackageBytes(out name).SequenceEqual(present ? embedded : local)
            && name == EmbeddedZipResourceName);
        if (!present) return errors;
        if (!Path.GetFullPath(f.ConfigPath()).StartsWith(Path.GetFullPath(".") + Path.DirectorySeparatorChar))
            throw new Exception("Configuración fuera de la prueba");
        f.txtIp.Text = " fixture "; f.txtUser.Text = " usuario ";
        f.SaveConfig();
        f.txtIp.Text = f.txtUser.Text = ""; f.LoadSavedConfig();
        Test("persistencia", f.txtIp.Text == "fixture" && f.txtUser.Text == "usuario"
            && File.ReadAllLines(f.ConfigPath()).Length == 2);
        File.WriteAllText(f.ConfigPath(), "otro");
        f.LoadSavedConfig();
        Test("parcial", f.txtIp.Text == "otro" && f.txtUser.Text == "usuario");
        Test("resumen", f.ExtractRokuInstallResult("<font>Uno</font><font>Uno</font><font><b>Dos</b></font>") == "Uno Dos");
        Test("límite", f.ExtractRokuInstallResult(new string('a', 251)).Length == 250);
        Reply(200, "<r><friendly-device-name> A </friendly-device-name><user-device-name>B</user-device-name>"
            +"<model-name> Modelo </model-name><developer-enabled>TRUE</developer-enabled><video-mode>2160p</video-mode></r>");
        var d = f.QueryDeviceInfo("fixture");
        Test("preferencias", d.FriendlyName == "A" && d.ModelName == "Modelo" && d.DevEnabled && d.SupportsHevcHint);
        Reply(200, "<r><user-device-name>B</user-device-name><supports-4k>true</supports-4k></r>");
        d = f.QueryDeviceInfo("fixture");
        Test("alternos", d.FriendlyName == "B" && !d.DevEnabled && d.SupportsHevcHint);
        Reply(200, "<r>");
        Test("XML-incompleto", f.QueryDeviceInfo("fixture") == null);
        foreach (int status in new[]{0, 503}) {
            Reply(status);
            Test("consulta-" + status, f.QueryDeviceInfo("fixture") == null);
            Reply(status);
            f.output = "";
            f.BtnLaunch_Click(null, EventArgs.Empty);
            Test("lanzamiento-" + status, f.output.Contains("No se pudo abrir"));
        }
        Reply(200); f.output = ""; f.BtnLaunch_Click(null, EventArgs.Empty);
        Test("lanzamiento-200", f.output.Contains("enviado"));
        return errors;
    }
}
"""


def render(source):
    fixture = HARNESS.split("    static int Main")[0].replace(
        "public int Timeout;", "public int Timeout; public long ContentLength;")
    parts = ["using System.Linq; using System.Xml;", fixture,
             source[source.index("    public class RokuDevice"):source.index("    public class MainForm")]]
    parts.extend(line for line in source.splitlines() if " EmbeddedBuildVersion =" in line
                 or " EmbeddedZipResourceName =" in line)
    for name in ("ConfigPath", "LoadSavedConfig", "SaveConfig", "GetPackageBytes", "HasEmbeddedZip",
                 "ReadEmbeddedBuildVersion", "GetXmlTag", "QueryDeviceInfo", "BtnLaunch_Click",
                 "ExtractRokuInstallResult"):
        start = re.search(r"^        private (?:static )?\S+ " + name + r"\(", source, re.M).start()
        parts.append(source[start:source.index("\n        }", start) + 10])
    return "\n".join([*parts, MAIN])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--baseline", action="store_true")
    parser.add_argument("--candidate", type=Path)
    parser.add_argument("--identity", default=ID,
                        choices=sorted(p.name for p in (ROOT / "build/manifests").glob("*-*") if p.is_dir()))
    args = parser.parse_args()
    if args.candidate is None:
        args.candidate = ROOT / "dist/experimental" / args.identity
    old = inventory()
    record = json.loads((ROOT / "build/manifests" / args.identity / "build-manifest.json").read_text())
    source = subprocess.check_output(["git", "show", f"{BASE}:{SOURCE}"], cwd=ROOT) if args.baseline else (ROOT / SOURCE).read_bytes()
    print("SHA256 fuente", hashlib.sha256(source).hexdigest())
    sdk = Path(shutil.which("dotnet")).resolve()
    refs = list((sdk.parent / "packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll"))
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    errors = 0
    for version, exe, digest in [(49, ROOT / "XuperTV-Instalador.exe", old["sha256"]),
                                 (50, args.candidate / "Installer.exe", record["artifacts"]["Installer.exe"]["sha256"]),
                                 (0, None, None)]:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)
            (path / "Fixture.cs").write_text(render(source.decode()))
            (path / "Fixture.runtimeconfig.json").write_text(
                '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
            (path / "external.zip").write_bytes((ROOT / ZIP).read_bytes())
            options = []
            data = b""
            if exe:
                binary = exe.read_bytes()
                if hashlib.sha256(binary).hexdigest() != digest:
                    raise ValueError(exe.name)
                resource, = dnfile.dnPE(data=binary).net.resources
                data = resource.data
                reference = ROOT / "XuperTV-vManguangua-fixed.zip" if version == 49 else args.candidate / "Channel.zip"
                if str(resource.name) != ZIP or data != reference.read_bytes():
                    raise ValueError("Recurso inesperado")
                options.append("-resource:input.zip," + ZIP)
                print(exe.name, digest, ZIP, hashlib.sha256(data).hexdigest())
            (path / "input.zip").write_bytes(data)
            env = dict(os.environ, HOME=tmp, TMPDIR=tmp, XDG_DATA_HOME=tmp)
            subprocess.run([sdk, compiler, "-nologo", "-nowarn:0169,0649,0414", "-out:Fixture.dll", *("-r:" + str(d) for d in refs),
                            *options, "Fixture.cs"], cwd=tmp, env=env, check=True, timeout=30)
            result = subprocess.run([sdk, "Fixture.dll", str(version)], cwd=tmp, env=env,
                                    timeout=20, text=True, stdout=subprocess.PIPE)
            print(result.stdout, end="")
            if result.returncode != result.stdout.count("ok=False"):
                raise RuntimeError("Ejecución interrumpida")
            errors += result.returncode
    print("Fallos", errors)
    return int(errors > 0)


if __name__ == "__main__":
    raise SystemExit(main())
