"""Compila sin ejecutar los dos formularios contra referencias de .NET Framework."""
import hashlib
import os
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

import dnfile

from packages import CHANNEL, build

PACKAGE = Path(os.environ.get("XPR_NET48", "/tmp/xpr-net48.nupkg"))
EXPECTED = "8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2"
SDK = Path(shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet").resolve()


def main():
    if hashlib.sha256(PACKAGE.read_bytes()).hexdigest() != EXPECTED:
        raise ValueError("Referencia de .NET Framework distinta")
    print("Microsoft.NETFramework.ReferenceAssemblies.net48 1.0.3", EXPECTED)
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp)
        package = out / "candidate.zip"
        build(CHANNEL, package)
        common = ["mscorlib", "System", "System.Core", "System.Drawing", "System.Windows.Forms"]
        for name, extra in [("Bridge", ["System.Web.Extensions"]), ("Installer", ["System.Xml", "System.IO.Compression"])]:
            source = CHANNEL / "installer" / ("XuperTv" + name + ".cs")
            exe = out / (name + ".exe")
            with zipfile.ZipFile(PACKAGE) as archive:
                refs = [archive.extract("build/.NETFramework/v4.8/" + ref + ".dll", out)
                        for ref in common + extra]
            args = [SDK, SDK.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll",
                    "-nologo", "-nostdlib+", "-target:winexe", "-optimize+", "-deterministic",
                    "-langversion:5", "-out:" + exe.name, *("-r:" + r for r in refs)]
            if name == "Installer":
                args.append("-resource:candidate.zip,XuperTV-v3-fixed.zip")
            subprocess.run([*args, source], cwd=tmp, check=True, timeout=60)
            pe = dnfile.dnPE(data=exe.read_bytes())
            if not pe.net or not pe.net.struct.EntryPointTokenOrRva:
                raise ValueError(name)
            if name == "Installer":
                embedded, = pe.net.resources
                if embedded.data != package.read_bytes():
                    raise ValueError("ZIP incorporado distinto")
            print(name, "punto de entrada CLR", hex(pe.net.struct.EntryPointTokenOrRva),
                  "recursos", len(pe.net.resources), "SHA-256", hashlib.sha256(exe.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
