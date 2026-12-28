"""Verifica en procfs que Bridge libere el archivo al terminar cada lectura."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path  # noqa: E402


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--mutant", action="store_true")
    args = cli.parse_args()
    if not Path("/proc/self/fd").is_dir():
        cli.error("This regression requires Linux procfs")
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    src = desktop_source_path(ROOT, "bridge")
    output.mkdir()
    original = src.read_bytes()
    text = original.decode("utf-8-sig")
    companion = src.with_name("BridgeHlsFileReads.cs")
    if companion.is_file():
        text = companion.read_text(encoding="utf-8-sig")
    visibility = "internal" if "internal static class BridgeHlsFileReads" in text else "private"
    playlist_start = text.index("        " + visibility + " static string ReadSharedText")
    start = text.index("        " + visibility + " static byte[] ReadSharedBytes", playlist_start)
    playlist = text[playlist_start:start]
    stop = (text.rindex("\n    }") if companion.is_file() else
            text.index("        private static bool ReadHttpRequest", start))
    fragment = text[start:stop]
    if args.mutant:
        old = "using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))"
        if fragment.count(old) != 1:
            raise ValueError("Could not apply exact original mutation")
        fragment = ("private static System.Collections.Generic.List<FileStream> retained = "
                    "new System.Collections.Generic.List<FileStream>();\n" +
                    fragment.replace(old, old.removeprefix("using (").removesuffix(")") +
                                     "; retained.Add(fs);"))
    declarations = output / "Declarations.cs"
    declarations.write_text(
        "using System; using System.IO; using System.Text; using System.Threading;\n"
        "internal static partial class Replay {\n" + playlist + fragment + "}\n"
    )
    config = output / "Replay.runtimeconfig.json"
    config.write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
    paths = sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
    cmd = [str(sdk/"dotnet"), str(sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll"),
           "-nologo", "-nostdlib+", "-target:exe", "-deterministic+", "-langversion:5",
           f"-out:{output/'Replay.dll'}", *("-r:"+str(p) for p in sorted(paths.glob("*.dll"))),
           str(declarations), str(HERE/"Replay.cs")]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output/"home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    print("Bridge_sha256=" + hashlib.sha256(original).hexdigest(), flush=True)
    return subprocess.run([str(sdk/"dotnet"), str(output/"Replay.dll"), str(output)], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
