"""Prueba el callback productivo del sondeo con un productor doble."""

import os
from pathlib import Path
import subprocess
import sys

if len(sys.argv) not in (3, 4):
    raise SystemExit("Usage: replay.py DOTNET_SDK NEW_OUTPUT_DIR [NET48_REFERENCES]")

sdk, out = (Path(value).resolve() for value in sys.argv[1:3])
out.mkdir()
source = Path(__file__).resolve().parents[3] / "xupertv-desktop/bridge/XuperTvBridge.cs"
probe_source = source.with_name("BridgeAudioProbe.cs")
text = (probe_source if probe_source.is_file() else source).read_text(encoding="utf-8-sig")
start = text.index("                probe.ErrorDataReceived +=")
end = text.index("\n                };", start) + len("\n                };")
cleanup_start = text.index("                finally", end)
cleanup_open = text.index("{", cleanup_start)
cleanup_end = text.index("\n                }\n            }", cleanup_open)
cleanup = text[cleanup_open + 1:cleanup_end]
fixture = out / "Replay.cs"
fixture.write_text(
    """using System;
using System.Text;

internal static class Replay
{
    private sealed class Diagnostic
    {
        internal string Data;
    }

    private sealed class Producer
    {
        internal Action<object, Diagnostic> ErrorDataReceived;
        internal bool HasExited, RejectKill;
        internal int Kills, Wait;
        internal void Kill()
        {
            Kills++;
            if (RejectKill) throw new InvalidOperationException("synthetic exit race");
        }
        internal void WaitForExit(int timeout) { Wait = timeout; }

        internal void Emit(string text)
        {
            ErrorDataReceived(this, new Diagnostic { Data = text });
        }
    }

    private static bool Verify(int length, bool expectedOverflow, string label)
    {
        var report = new StringBuilder();
        bool complete = false, overflow = false;
        var probe = new Producer();
"""
    + text[start:end]
    + """
        probe.Emit(new string('a', length));
        probe.Emit(null);
        int expectedLength = expectedOverflow ? 0 : 65536;
        bool ok = complete && overflow == expectedOverflow &&
                  report.Length == expectedLength;
        Console.WriteLine((ok ? "PASS " : "FAIL ") + label);
        return ok;
    }

    private static void Cleanup(Producer probe)
    {
"""
    + cleanup
    + """
    }

    private static bool VerifyCleanup(bool exited, bool rejectKill, int wait, string label)
    {
        var probe = new Producer { HasExited = exited, RejectKill = rejectKill };
        Cleanup(probe);
        bool ok = probe.Kills == (exited ? 0 : 1) && probe.Wait == wait;
        Console.WriteLine((ok ? "PASS " : "FAIL ") + label);
        return ok;
    }

    private static int Main()
    {
        int limit = 65536 - Environment.NewLine.Length;
        bool exact = Verify(limit, false, "Capture retains exactly the permitted size");
        bool above = Verify(limit + 1, true, "Capture rejects a line whose terminator exceeds the limit");
        bool stopped = VerifyCleanup(false, false, 250, "Live probe stops and waits within the existing budget");
        bool exited = VerifyCleanup(true, false, 0, "Exited probe needs no kill or wait");
        bool raced = VerifyCleanup(false, true, 250, "Wait remains bounded when probe termination fails");
        return exact && above && stopped && exited && raced ? 0 : 1;
    }
}
""",
    encoding="utf-8",
)
(out / "Replay.runtimeconfig.json").write_text(
    '{"runtimeOptions":{"tfm":"net8.0","framework":'
    '{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}',
    encoding="utf-8",
)
dotnet = sdk / ("dotnet.exe" if os.name == "nt" else "dotnet")
references = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
assembly = out / "Replay.dll"
if len(sys.argv) == 4:
    refs = Path(sys.argv[3]).resolve(strict=True)
    references = [refs / name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
    assembly = out / "Replay.exe"
environment = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(out / "home"),
                   DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
subprocess.run(
    [dotnet, sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-langversion:5",
     "-nostdlib+", "-target:exe", f"-out:{assembly}",
     *("-r:" + str(reference) for reference in references),
     fixture],
    env=environment, check=True, timeout=30,
)
if len(sys.argv) == 4:
    print("COMPILED_NOT_RUN: net48 audio probe cleanup characterization")
    sys.exit(0)
raise SystemExit(subprocess.run([dotnet, assembly], env=environment, timeout=15).returncode)
