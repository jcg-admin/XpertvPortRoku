"""Ejecuta la suscripción real de Bridge con un proceso sintético."""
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
    start = source.index("            proc.Exited +=")
    if lifecycle.is_file():
        stop = source.index(";", start) + 1
        callbacks = lifecycle.read_text(encoding="utf-8-sig")
        observer = callbacks[callbacks.index("        private void ObserveTranscodeExit("):
                             callbacks.rindex("\n    }")]
    else:
        stop = source.index("            };", start) + len("            };")
        observer = ""
    branch = source.index("\n", source.index("                if (File.Exists(m3u8Path)")) + 1
    branch = source.index("\n                }", branch) + len("\n                }")
    ready_from = source.index("if (BridgeHlsReadiness.IsReadable")
    ready_start = source.index("{", ready_from)
    ready_stop = source.index("}", ready_start)
    ready_body = source[ready_start + 1:ready_stop]
    stop_wait = source.index("                Thread.Sleep(120);", branch)
    readiness_exit = source[branch:stop_wait]
    program = output / "Subscription.cs"
    program.write_text("using System; internal sealed partial class Replay {\nprivate void Bind(Process proc) {\n"
                       + source[start:stop] + "\n}\n" + observer
                       + "\nprivate bool ReadStartupExit(Process proc, long owner, string enc) {\n"
                       + readiness_exit + "\nreturn true;\n}\n"
                       + "private sealed class FixtureClock { internal long ElapsedMilliseconds; }\n"
                       + "private bool PublishReady(Process proc, long owner, long elapsed = 0, long deadline = 1) {\n"
                       + "var budget = new FixtureClock { ElapsedMilliseconds = elapsed };\n"
                       + "do {" + ready_body + "} while (false);\nreturn false;\n}\n}\n", encoding="utf-8")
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
        print("COMPILED_NOT_RUN: net48 producer exit characterization")
    else:
        subprocess.run([sdk / "dotnet", dll], env=env, check=True, timeout=15)


if __name__ == "__main__":
    main()
