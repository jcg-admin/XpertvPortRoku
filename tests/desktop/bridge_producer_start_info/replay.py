"""Verifica la configuración real de arranque sin iniciar un proceso."""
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
    lifecycle = bridge / "BridgeFfmpegLifecycle.cs"
    launch = source.index("        private bool LaunchTranscode(")
    start = source.index("            ProcessStartInfo psi =", launch)
    stop = source.index("            Process proc =", start)
    helper = lifecycle.read_text(encoding="utf-8")
    methods = ""
    if "private static ProcessStartInfo BuildTranscodeStartInfo(" in helper:
        begin = helper.index("        private static ProcessStartInfo BuildTranscodeStartInfo(")
        closing = "\n        }"
        end = helper.index(closing, begin) + len(closing)
        methods = helper[begin:end]
    program = output / "StartInfo.cs"
    program.write_text("using System.Diagnostics;\ninternal sealed partial class Replay {\n"
                       "private static ProcessStartInfo Build(string ffmpegPath, string args) {\n"
                       + source[start:stop] + "return psi;\n}\n" + methods + "\n}\n",
                       encoding="utf-8")
    runtime = {"runtimeOptions": {"tfm": "net8.0", "framework":
               {"name": "Microsoft.NETCore.App", "version": "8.0.34"}}}
    (output / "Replay.runtimeconfig.json").write_text(json.dumps(runtime), encoding="utf-8")
    references = sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
    dll = output / "Replay.dll"
    command = [sdk / "dotnet", sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nostdlib+",
               "-target:exe", "-deterministic+", "-langversion:5", f"-out:{dll}",
               *("-r:" + str(ref) for ref in sorted(references.glob("*.dll"))), program, HERE / "Replay.cs"]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(command, env=env, check=True, timeout=30)
    subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
