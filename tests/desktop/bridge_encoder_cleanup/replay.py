"""Prueba la detección de codificador con productores dobles."""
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
    module = bridge / "BridgeEncoderProbe.cs"
    source = (module if module.is_file() else bridge / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
    access = "internal" if module.is_file() else "private"
    start = source.index("        " + access + " static string DetectEncoder(")
    stop = source.rindex("\n    }")
    arguments = (bridge / "BridgeEncoderArguments.cs").read_text(encoding="utf-8-sig")
    encoder_start = arguments.index("        private static string BuildVideoEncoderArguments(")
    encoder_end = arguments.index("\n        // Construye", encoder_start)
    program = output / "Detection.cs"
    program.write_text("using System; internal sealed partial class Replay {\n"
                       + source[start:stop] + "\n" + arguments[encoder_start:encoder_end] + "\n}\n", encoding="utf-8")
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
               *("-r:" + str(ref) for ref in references), program, HERE / "Replay.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(command, env=env, check=True, timeout=30)
    if options.net48_references:
        print("COMPILED_NOT_RUN: net48 encoder cleanup characterization")
    else:
        subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
