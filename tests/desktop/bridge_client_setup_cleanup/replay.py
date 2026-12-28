"""Comprueba quién libera la conexión si falla la preparación HTTP."""
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: replay.py DOTNET_SDK NEW_OUTPUT_DIR")
    sdk, output = (Path(arg).resolve() for arg in sys.argv[1:])
    output.mkdir()
    bridge = ROOT / "xupertv-desktop/bridge/XuperTvBridge.cs"
    text = bridge.read_text(encoding="utf-8-sig")
    start = text.index("private void HandleClient(")
    connection = bridge.with_name("BridgeClientConnection.cs")
    prefix = text[start:text.index("string method;", start)]
    if connection.is_file():
        module = connection.read_text(encoding="utf-8-sig")
        sockets = (prefix + "}); }\n" +
                   module[module.index("    internal static class BridgeClientConnection"):module.rindex("\n}")])
    else:
        # Mantén los ámbitos productivos; detén el fixture antes del análisis HTTP.
        sockets = prefix + "}" * (prefix.count("{") - 2) + "} catch { } }"
    source = output / "ClientSetup.cs"
    source.write_text(
        "using System; internal sealed partial class Replay {\n" + sockets + "\n}\n", encoding="utf-8"
    )
    (output / "Replay.runtimeconfig.json").write_text(
        '{"runtimeOptions":{"tfm":"net8.0","framework":'
        '{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}', encoding="utf-8"
    )
    refs = sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
    assembly = output / "Replay.dll"
    dotnet = sdk / ("dotnet.exe" if os.name == "nt" else "dotnet")
    argv = [dotnet, sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll",
            "-nologo", "-langversion:5", "-nostdlib+", "-target:exe", f"-out:{assembly}",
            *("-r:" + str(path) for path in sorted(refs.glob("*.dll"))),
            source, HERE / "Replay.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(argv, env=env, check=True, timeout=30)
    return subprocess.run([dotnet, assembly], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
