"""Prueba la asociación fuente-headers del coordinador Bridge sin transporte ni FFmpeg."""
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
    options = cli.parse_args()
    sdk = options.sdk.resolve(strict=True)
    output = options.output.resolve()
    output.mkdir()
    bridge = ROOT / "xupertv-desktop/bridge"
    source = (bridge / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
    request = bridge / "BridgeHttpRequest.cs"
    start = source.index("        internal sealed class SessionOperations")
    stop = source.index("        private bool CanStart(", start)
    convert_start = source.index("        private static Dictionary<string, string> ToStrDict(")
    convert_stop = source.index("        private void BtnFirewall_Click(", convert_start)
    presentation = (bridge / "BridgeUiUpdates.cs").read_text(encoding="utf-8-sig")
    label_start = presentation.index("        private void SetStreamLabel(")
    label_stop = presentation.index("        private void PresentIdleAfterStop(", label_start)
    program = output / "SessionHandler.cs"
    program.write_text(
        "using System; using System.Collections.Generic; using System.Diagnostics; "
        "using System.IO; namespace XuperTvBridge { public partial class BridgeForm {\n"
        + source[start:stop] + source[convert_start:convert_stop]
        + presentation[label_start:label_stop] + "} }\n", encoding="utf-8")
    runtime = {"runtimeOptions": {"tfm": "net8.0", "framework":
               {"name": "Microsoft.NETCore.App", "version": "8.0.34"}}}
    (output / "Replay.runtimeconfig.json").write_text(json.dumps(runtime), encoding="utf-8")
    references = sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
    dll = output / "Replay.dll"
    command = [sdk / "dotnet", sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nostdlib+",
               "-target:exe", "-deterministic+", "-langversion:5", f"-out:{dll}",
               *("-r:" + str(ref) for ref in sorted(references.glob("*.dll"))), program, request, bridge / "BridgeSessionPolicy.cs", HERE / "Replay.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(command, env=env, check=True, timeout=30)
    subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
