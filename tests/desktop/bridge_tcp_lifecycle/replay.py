"""Ejecuta el ciclo de vida TCP productivo con dobles que no abren sockets."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def declarations():
    bridge = ROOT / "xupertv-desktop/bridge"
    companion = bridge / "BridgeTcpListenerLifecycle.cs"
    if companion.is_file():
        text = companion.read_text(encoding="utf-8")
        return text[text.index("        private TcpListener listener;"):text.rindex("\n    }")]
    text = (bridge / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
    fields = text[text.index("        private TcpListener listener;"):text.index("        private string ffmpegPath")]
    start_from = text.index("                listener = new TcpListener(")
    start_end = "                acceptThread.Start();\n"
    start = text[start_from:text.index(start_end, start_from) + len(start_end)]
    stop_from = text.index("            running = false;", text.index("        private void StopServer()"))
    stop = text[stop_from:text.index("            KillActiveStream();", stop_from)]
    accept = text[text.index("        private void AcceptLoop()"):text.index("        private string ProbeAudioTracks(")]
    return fields + "private void StartTcpListener() {\n" + start + "}\nprivate void StopTcpListener() {\n" + stop + "}\n" + accept


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--loopback", action="store_true")
    cli.add_argument("--net48-references", type=Path,
                     help="Compile against .NET Framework 4.8 references without running")
    args = cli.parse_args()
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    output.mkdir()
    program = output / "ListenerLifecycle.cs"
    source = declarations()
    fixture = HERE / "Replay.cs"
    imports = ""
    if args.loopback:
        binding = "new TcpListener(IPAddress.Any, DefaultPort)"
        if source.count(binding) != 1:
            raise ValueError("Expected exactly one controlled listener binding")
        source = source.replace(binding, "new TcpListener(IPAddress.Loopback, DefaultPort)")
        imports = "using System.Net; using System.Net.Sockets; using System.Threading;\n"
        fixture = HERE / "Loopback.cs"
    program.write_text(imports + "internal sealed partial class Replay {\n" + source + "\n}\n",
                       encoding="utf-8")
    if args.net48_references is None:
        runtime = {"runtimeOptions": {"tfm": "net8.0", "framework":
                   {"name": "Microsoft.NETCore.App", "version": "8.0.34"}}}
        (output / "Replay.runtimeconfig.json").write_text(json.dumps(runtime), encoding="utf-8")
        refs = sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
        assemblies = sorted(refs.glob("*.dll"))
        assembly = output / "Replay.dll"
    else:
        refs = args.net48_references.resolve(strict=True)
        assemblies = [(refs / name).resolve(strict=True)
                      for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        assembly = output / "Replay.exe"
    dotnet = sdk / ("dotnet.exe" if os.name == "nt" else "dotnet")
    command = [dotnet, sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nostdlib+",
               "-target:exe", "-langversion:5", "-deterministic+", f"-out:{assembly}",
               *("-r:" + str(ref) for ref in assemblies), program, fixture]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output / "home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1")
    subprocess.run(command, env=env, check=True, timeout=30)
    if args.net48_references is None:
        subprocess.run([dotnet, assembly], env=env, check=True, timeout=15)
    else:
        print("Declarations_sha256=" + hashlib.sha256(program.read_bytes()).hexdigest())
        print("Fixture_sha256=" + hashlib.sha256(fixture.read_bytes()).hexdigest())
        print("COMPILED_NOT_RUN: net48 listener characterization")


if __name__ == "__main__":
    main()
