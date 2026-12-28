"""Compila declaraciones literales de Bridge; no inicia conexiones ni procesos del producto."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--mutant", action="store_true")
    cli.add_argument("--net48-references", type=Path, help="Compile only; do not run")
    args = cli.parse_args()
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    output.mkdir()
    src = desktop_source_path(ROOT, "bridge")
    original = src.read_bytes()
    text = original.decode("utf-8-sig")
    companion = src.with_name("BridgeHttpResponse.cs")
    response_source = companion.read_text(encoding="utf-8-sig") if companion.is_file() else text
    start = response_source.index("        private static bool SendJson")
    stop = (response_source.rindex("\n    }") if companion.is_file() else
            response_source.index("        private static Dictionary<string, string> ToStrDict", start))
    response = response_source[start:stop] + "\n"
    def extract(start, stop):
        return text[text.index(start):text.index(stop)]
    encoder_boundary = "        private static string BuildVideoEncoderArguments"
    if encoder_boundary not in text:
        encoder_boundary = "        private bool LaunchTranscode"
    session = src.with_name("BridgeSessionPolicy.cs")
    if session.is_file():
        policies = session.read_text(encoding="utf-8-sig")
        standalone = "    internal static class BridgeSessionPolicy"
        if standalone in policies:
            policy = policies[policies.index(standalone):policies.rindex("\n}")] + "\n"
            policy += ("private static bool CanReplaceSession(bool running, long epoch, long? admission, string active, string expected) "
                       "{ return BridgeSessionPolicy.CanReplaceSession(running, epoch, admission, active, expected); }\n"
                       "private static bool CanSendSessionResponse(bool running, long epoch, long owner, string active, string requested, long elapsed) "
                       "{ return BridgeSessionPolicy.CanSendSessionResponse(running, epoch, owner, active, requested, elapsed); }\n")
        else:
            policy_start = policies.index("        private static bool IsCurrentOwner")
            policy = policies[policy_start:policies.rindex("\n    }")] + "\n"
    else:
        policy = extract("        private static bool IsCurrentOwner", encoder_boundary)
    fragment = policy + response
    if args.mutant:
        old = "return isRunning && epoch == owner;"
        if fragment.count(old) != 1:
            raise ValueError("Could not apply exact original mutation")
        fragment = fragment.replace(old, "return isRunning;")
    declarations = output / "Declarations.cs"
    declarations.write_text("using System; using System.IO; using System.Text;\n"
                            "internal static partial class Replay {\n" + fragment + "}\n")
    config = output / "Replay.runtimeconfig.json"
    config.write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
    paths = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    assembly = output / "Replay.dll"
    if args.net48_references:
        root = args.net48_references.resolve(strict=True)
        paths = [(root / name).resolve(strict=True)
                 for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        assembly = output / "Replay.exe"
    cmd = [str(sdk/"dotnet"), str(sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll"),
           "-nologo", "-nostdlib+", "-target:exe", "-deterministic+", "-langversion:5",
           f"-out:{assembly}", *("-r:"+str(p) for p in paths),
           str(declarations), str(HERE/"Replay.cs")]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output/"home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    print("Bridge_sha256=" + hashlib.sha256(original).hexdigest(), flush=True)
    if args.net48_references:
        print("Declarations_sha256=" + hashlib.sha256(declarations.read_bytes()).hexdigest())
        print("Fixture_sha256=" + hashlib.sha256((HERE / "Replay.cs").read_bytes()).hexdigest())
        print("COMPILED_NOT_RUN: net48 SID reuse characterization")
        return 0
    return subprocess.run([str(sdk/"dotnet"), str(assembly)], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
