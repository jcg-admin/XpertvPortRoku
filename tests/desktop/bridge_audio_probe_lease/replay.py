"""Prueba el sondeo de audio Bridge sin iniciar procesos."""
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
    options = cli.parse_args()
    sdk = options.sdk.resolve(strict=True)
    output = options.output.resolve()
    output.mkdir()
    bridge = ROOT / "xupertv-desktop/bridge"
    source = (bridge / "BridgeAudioProbe.cs").read_text(encoding="utf-8-sig")
    start = source.index("        private string ProbeAudioTracks(")
    stop = source.rindex("\n    }")
    program = output / "AudioProbe.cs"
    program.write_text("using System; using System.Collections.Generic; using System.Text; "
                       "using System.Threading; using System.Diagnostics; using XuperTvBridge; "
                       "internal sealed partial class Replay {\n" + source[start:stop] + "}\n",
                       encoding="utf-8")
    runtime = {"runtimeOptions": {"tfm": "net8.0", "framework":
               {"name": "Microsoft.NETCore.App", "version": "8.0.34"}}}
    (output / "Replay.runtimeconfig.json").write_text(json.dumps(runtime), encoding="utf-8")
    references = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    dll = output / "Replay.dll"
    if options.net48_references:
        references = [options.net48_references / name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        dll = output / "Replay.exe"
    command = [sdk / "dotnet", sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nostdlib+",
               "-target:exe", "-deterministic+", "-langversion:5", f"-out:{dll}",
               *("-r:" + str(ref) for ref in references), program, HERE / "Replay.cs", bridge / "BridgeAudioMapping.cs",
               bridge / "BridgeSessionPolicy.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(command, env=env, check=True, timeout=30)
    if options.net48_references:
        print("COMPILED_NOT_RUN: net48 audio probe lease")
    else:
        subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
