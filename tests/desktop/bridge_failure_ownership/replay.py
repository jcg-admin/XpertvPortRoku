"""Prueba la salida de error real del Bridge en memoria, sin iniciar el producto."""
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
    label = source.index('            operations.Label("Transmisión activa: error al iniciar fuente");')
    start = source.rindex("            lock (procLock)", 0, label)
    end = source.index("        private bool CanStart(", label)
    response = (bridge / "BridgeHttpResponse.cs").read_text(encoding="utf-8-sig")
    response = response[response.index("        private static bool SendJson"):response.rindex("\n    }")]
    policy = (bridge / "BridgeSessionPolicy.cs").read_text(encoding="utf-8-sig")
    standalone = "    internal static class BridgeSessionPolicy"
    if standalone in policy:
        policy = policy[policy.index(standalone):policy.rindex("\n}")]
    else:
        policy = policy[policy.index("        private static bool IsCurrentOwner"):policy.rindex("\n    }")]
    program = output / "FailureTail.cs"
    program.write_text(
        "using System; using System.IO; using System.Text; internal sealed partial class Replay {\n"
        "private void SendFailure(Stream ns, long owner, TestOperations operations) {\n"
        + source[start:end] + response + "\n" + policy + "\n}\n", encoding="utf-8")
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
