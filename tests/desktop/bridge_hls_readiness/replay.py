"""Ejecuta el predicado productivo HLS sin iniciar el servidor o FFmpeg."""

import argparse
import os
from pathlib import Path
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--fixture", type=Path, nargs=2, metavar=("PLAYLIST", "SEGMENT"))
    args = parser.parse_args()
    sdk, output = args.sdk.resolve(strict=True), args.output.resolve()
    output.mkdir()
    dotnet = sdk / ("dotnet.exe" if sys.platform == "win32" else "dotnet")
    root = Path(__file__).resolve().parents[3]
    bridge = root / "xupertv-desktop/bridge/XuperTvBridge.cs"
    source = bridge.read_text(encoding="utf-8-sig")
    start = source.index("        private static bool IsHlsReady(")
    stop = source.index("        private static bool IsHlsSessionCurrent(", start)
    declarations = output / "Declarations.cs"
    declarations.write_text(
        "using System; using System.IO; internal static partial class Replay {\n"
        + source[start:stop] + "}\n",
        encoding="utf-8",
    )
    loop_start = source.index("                    long segLen = 0;") if "                    long segLen = 0;" in source else -1
    if loop_start >= 0:
        loop_stop = source.index("                    if (IsHlsReady", loop_start)
        admission = source[loop_start:loop_stop] + "return IsHlsReady(playlist, segLen);"
    else:
        assert ("if (BridgeHlsReadiness.IsReadable(txt, firstSegPath))" in source or
                "if (BridgeHlsReadiness.IsReadable(txt, firstSegPath, current))" in source)
        admission = "return BridgeHlsReadiness.IsReadable(playlist, firstSegPath);"
    with declarations.open("a", encoding="utf-8") as handle:
        handle.write("internal static partial class Replay { private static bool CheckSegment(string playlist, string firstSegPath) {"
                     + admission + "}}")
    companion = bridge.with_name("BridgeHlsReadiness.cs")
    refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    dll = output / "Replay.dll"
    dll.with_suffix(".runtimeconfig.json").write_text(
        '{"runtimeOptions":{"tfm":"net8.0","framework":'
        '{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}',
        encoding="utf-8",
    )
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(
        [str(dotnet), str(sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll"),
         "-nologo", "-nostdlib+", "-deterministic+", "-target:exe", "-langversion:5",
         "-out:" + str(dll), *("-r:" + str(ref) for ref in refs), str(declarations),
         str(Path(__file__).with_name("Replay.cs")),
         *([str(companion)] if companion.is_file() else [])],
        check=True, timeout=30, env=env,
    )
    return subprocess.run([str(dotnet), str(dll), *(str(path.resolve(strict=True)) for path in (args.fixture or []))], timeout=15, env=env).returncode


if __name__ == "__main__":
    raise SystemExit(main())
