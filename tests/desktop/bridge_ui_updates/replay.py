"""Caracteriza el despacho productivo de etiquetas y log con controles de prueba."""
import argparse
import json
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--net48-references", type=Path)
    args = cli.parse_args()
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    output.mkdir()
    bridge = ROOT / "xupertv-desktop/bridge"
    companion = bridge / "BridgeUiUpdates.cs"
    source = (companion if companion.is_file() else bridge / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
    methods = source[source.index("        private void SetStreamLabel("):source.rindex("\n    }")]
    main_source = (bridge / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
    start = main_source.index("        private void StartServer()")
    shutdown_end = ("        private string ProbeAudioTracks(" if "private string ProbeAudioTracks(" in main_source
                    else "        private void HandleClient(")
    stop = main_source.index(shutdown_end, start)
    methods += "\n" + main_source[start:stop]
    if "        private void PresentStoppedServer()" in source:
        start = source.index("        private void PresentStoppedServer()")
        stop = source.index("        private void SetStreamLabel(", start)
        methods += "\n" + source[start:stop]
    stop_route = main_source.index('if (method == "POST" && path == "/stop")')
    route_start = main_source.index("{", stop_route) + 1
    route_indent = main_source[main_source.rindex("\n", 0, stop_route) + 1:stop_route]
    route_end = main_source.index("\n" + route_indent + "}\n", route_start)
    methods += ("\nprivate void DispatchStop(object ns, System.Collections.Generic.Dictionary<string, string> hdrs) {\n"
                + main_source[route_start:route_end] + "\n}\n")
    state = bridge / "BridgePortStatus.cs"
    if state.is_file():
        port_source = state.read_text(encoding="utf-8-sig")
        port_source = port_source.replace("IPGlobalProperties.GetIPGlobalProperties().GetActiveTcpListeners()", "FixtureListeners()")
        methods += port_source[port_source.index("    internal enum BridgePortState"):port_source.rindex("\n}")]
    program = output / "UiUpdates.cs"
    program.write_text("using System; using System.Net; using System.Net.NetworkInformation;\ninternal sealed partial class Replay {\n" + methods + "\n}\n",
                       encoding="utf-8")
    runtime = {"runtimeOptions": {"tfm": "net8.0", "framework":
               {"name": "Microsoft.NETCore.App", "version": "8.0.34"}}}
    (output / "Replay.runtimeconfig.json").write_text(json.dumps(runtime), encoding="utf-8")
    refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    dll = output / "Replay.dll"
    if args.net48_references:
        refs = [args.net48_references / name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        dll = output / "Replay.exe"
    cmd = [sdk / "dotnet", sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nostdlib+",
           "-target:exe", "-deterministic+", "-langversion:5", f"-out:{dll}",
           *("-r:" + str(ref) for ref in refs), program, HERE / "Replay.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    if args.net48_references:
        print("COMPILED_NOT_RUN: net48 UI startup characterization")
    else:
        subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
