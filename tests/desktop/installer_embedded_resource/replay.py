"""Ejecuta sólo el lector C# con recursos sintéticos y sin WinForms."""

import argparse
from hashlib import file_digest
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[3]
SOURCE = ROOT / "xupertv-desktop/installer/XuperTvInstaller.cs"
HARNESS = """
    public static int Main(string[] args)
    {
        string name;
        byte[] data = new Fixture().GetPackageBytes(out name);
        string result = data == null ? "absent" : data.Length == 0 ? "empty" : String.Join(",", data);
        bool correctName = data == null ? name == null : name == EmbeddedZipResourceName;
        if (!correctName || args[0] != result) return 1;
        Console.WriteLine(args[0] + " PASS");
        return 0;
    }
}
"""


def fixture_source(path):
    content = path.read_text(encoding="utf-8")
    resource = re.search(r'private const string EmbeddedZipResourceName = "([^"]+)";', content)
    if resource is None:
        raise ValueError("Embedded resource constant missing")
    declaration = content.split("        private byte[] GetPackageBytes", 1)[1]
    methods = declaration.split("        // Se conserva el contrato", 1)[0]
    return (
        "using System; using System.IO; using System.Reflection; class Fixture {\n"
        + resource.group(0) + "\nprivate byte[] GetPackageBytes" + methods + HARNESS,
        resource[1],
    )


def replay(sdk, source):
    sdk = sdk.resolve(strict=True)
    compiler = sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    expected = (ROOT / "build/toolchain/compiler.sha256").read_text().splitlines()[0].split()[0]
    with compiler.open("rb") as file:
        if file_digest(file, "sha256").hexdigest() != expected:
            raise ValueError("Portable compiler identity differs from the pinned SDK")
    refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll"))
    if not refs or len({path.parent for path in refs}) != 1:
        raise ValueError("Expected one pinned net8 reference pack")
    code, logical_name = fixture_source(source)
    with TemporaryDirectory(prefix="xpr-installer-reader-") as folder:
        root = Path(folder)
        (root / "Fixture.cs").write_text(code, encoding="utf-8")
        (root / "Fixture.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":'
            '{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}'
        )
        (root / logical_name).write_bytes(b"local file must not be used")
        for expected_result, resource in (("absent", None), ("empty", b""), ("17,42,9", b"\x11\x2a\x09")):
            command = [str(sdk / "dotnet"), str(compiler), "-nologo", "-out:Fixture.dll",
                       *("-r:" + str(path) for path in refs)]
            if resource is not None:
                (root / "payload.bin").write_bytes(resource)
                command.append(f"-resource:payload.bin,{logical_name}")
            subprocess.run([*command, "Fixture.cs"], cwd=root, check=True, timeout=30)
            subprocess.run([sdk / "dotnet", "Fixture.dll", expected_result], cwd=root,
                           check=True, timeout=15)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--sdk", type=Path, required=True)
    args.add_argument("--source", type=Path, default=SOURCE)
    options = args.parse_args()
    replay(options.sdk, options.source)
