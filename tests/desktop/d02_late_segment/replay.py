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
    # Conserva la huella original; estabiliza únicamente las declaraciones generadas.
    text = original.decode("utf-8-sig").replace("\r\n", "\n").replace("\r", "\n")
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
        else:
            policy_start = policies.index("        private static bool IsCurrentOwner")
            policy = policies[policy_start:policies.rindex("\n    }")] + "\n"
    else:
        policy = extract("        private static bool IsCurrentOwner", encoder_boundary)
    hls_end = ("        private static string GetBridgeTempRoot" if "        private static string GetBridgeTempRoot" in text
               else "        private static bool ReadHttpRequest" if "private static bool ReadHttpRequest(" in text
               else "        private static Dictionary<string, string> ToStrDict")
    fragment = policy + response + extract(
                       "        private static bool IsHlsSessionCurrent", hls_end)
    fragment = (fragment.replace("DateTime.UtcNow", "FixtureUtcNow")
                .replace("Thread.Sleep(40)", "WaitForFixtureFile(40)")
                .replace("hlsWait.ElapsedMilliseconds",
                         "(onFixtureWait == null ? hlsWait.ElapsedMilliseconds : fixtureElapsed)"))
    reader = src.with_name("BridgeHlsFileReads.cs")
    if reader.is_file():
        shared_reads = reader.read_text(encoding="utf-8-sig")
        shared_reads = shared_reads.replace("Thread.Sleep(35)", "WaitForSegmentRetryFixture(35)")
        standalone = "    internal static class BridgeHlsFileReads"
        if standalone in shared_reads:
            fragment += shared_reads[shared_reads.index(standalone):shared_reads.rindex("\n}")] + "\n"
            fragment += "private static byte[] ReadSharedBytes(string path) { return BridgeHlsFileReads.ReadSharedBytes(path); }\n"
        else:
            fragment += shared_reads[shared_reads.index("        private static string ReadSharedText("):
                                     shared_reads.rindex("\n    }")] + "\n"
    else:
        fragment += extract("        private static string ReadSharedText", "        private static bool ReadHttpRequest")
    retirement = src.with_name("BridgeSessionRetirement.cs")
    if retirement.is_file():
        retired_source = retirement.read_text(encoding="utf-8-sig")
        fragment += retired_source[retired_source.index("        private long KillActiveStream("):
                                   retired_source.rindex("\n    }")] + "\n"
    shutdown_end = ("        private string ProbeAudioTracks(" if "private string ProbeAudioTracks(" in text
                    else "        private void HandleClient(")
    fragment += extract("        private void ShutdownAll()", shutdown_end)
    if args.mutant:
        old = "            if (current != null && !current()) return false;"
        if fragment.count(old) != 2:
            raise ValueError("Could not apply exact original mutation")
        last = fragment.rindex(old)
        fragment = fragment[:last] + fragment[last:].replace(old, "", 1)
    success_start = text.index("\n", text.index("                        string playUrl = ")) + 1
    success_end = text.index("\n                        return;", success_start)
    fragment += (
        "private void SendStartup(Stream ns, long owner, string sid, Action<string> present = null) {\n"
        + 'const string enc = "test", title = "fixture", playUrl = "fixture";\n'
        + "var operations = new StartupPresentation { Label = (label, current) => { if (present != null) present(label); } };\n"
        + 'var ser = new StartupSerializer(); var budget = Stopwatch.StartNew();\n'
        + text[success_start:success_end] + "\n"
        + "}\n"
    )
    if "private bool IsSessionPresentationCurrent(" in text:
        fragment += extract("        private bool IsSessionPresentationCurrent(", "        private bool CanStart(")
    launch_line = next(line.strip() for line in text.splitlines()
                       if "operations.Launch(" in line and "&& CanStart(owner, budget)" in line)
    launch_expression = launch_line.removeprefix("if (").split(" && CanStart(owner, budget)", 1)[0]
    call = "operations.Launch(sid, dir, title, srcUrl, hdrs, enc, startSec, owner, budget, audioMap)"
    if launch_expression.count(call) != 1:
        raise ValueError("Unexpected session launch expression")
    fragment += ("private bool LaunchForTest(Func<bool> launch, long owner, string sid) { return "
                 + launch_expression.replace(call, "launch()") + "; }\n")
    declarations = output / "Declarations.cs"
    fixture = HERE / "Replay.cs"
    preamble = ("using System; using System.IO; using System.Text; using System.Diagnostics; using System.Threading;\n"
                "internal sealed partial class Replay {\n")
    declarations.write_bytes((preamble + fragment + "}\n").encode("utf-8"))
    if args.net48_references is None:
        config = output / "Replay.runtimeconfig.json"
        config.write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
        refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
        assembly = output / "Replay.dll"
    else:
        root = args.net48_references.resolve(strict=True)
        refs = [(root / name).resolve(strict=True)
                for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        assembly = output / "Replay.exe"
    dotnet = sdk / ("dotnet.exe" if os.name == "nt" else "dotnet")
    cmd = [str(dotnet), str(sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll"),
           "-nologo", "-nostdlib+", "-target:exe", "-deterministic+", "-langversion:5",
           f"-out:{assembly}", *("-r:" + str(ref) for ref in refs),
           str(declarations), str(fixture)]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output/"home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    print("Bridge_sha256=" + hashlib.sha256(original).hexdigest(), flush=True)
    if args.net48_references is not None:
        print("Declarations_sha256=" + hashlib.sha256(declarations.read_bytes()).hexdigest())
        print("Fixture_sha256=" + hashlib.sha256(fixture.read_bytes()).hexdigest())
        print("COMPILED_NOT_RUN: net48 session retirement characterization")
        return 0
    return subprocess.run([str(dotnet), str(assembly)], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
