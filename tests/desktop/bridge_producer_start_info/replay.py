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
    cli.add_argument("--net48-references", type=Path)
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
    def method(signature):
        if signature not in helper:
            return ""
        begin = helper.index(signature)
        closing = "\n        }"
        end = helper.index(closing, begin) + len(closing)
        return helper[begin:end]

    diag_start = source.index("            proc.ErrorDataReceived +=", stop)
    diag_end = source.index("            proc.Exited +=", diag_start)
    program = output / "StartInfo.cs"
    program.write_text("using System; using System.Diagnostics;\ninternal sealed partial class Replay {\n"
                       "private static ProcessStartInfo Build(string ffmpegPath, string args) {\n"
                       + source[start:stop] + "return psi;\n}\n"
                       + method("        private static ProcessStartInfo BuildTranscodeStartInfo(")
                       + "\nprivate void Bind(FakeProducer proc) {\n" + source[diag_start:diag_end]
                       + "}\n" + method("        private void ObserveTranscodeDiagnostic(")
                       .replace("Process producer", "FakeProducer producer")
                       + "\n}\n", encoding="utf-8")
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
        print("COMPILED_NOT_RUN: net48 producer diagnostic characterization")
    else:
        subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
