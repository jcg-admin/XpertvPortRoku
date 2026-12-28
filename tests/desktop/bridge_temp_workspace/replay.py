"""Verifica la raíz temporal Bridge con las rutinas reales, sin iniciar el producto."""
from pathlib import Path
import os, subprocess, sys

if len(sys.argv) not in (3, 4):
    raise SystemExit("Usage: replay.py DOTNET_SDK NEW_OUTPUT_DIR [NET48_REFERENCES]")
sdk, out = (Path(value).resolve() for value in sys.argv[1:3])
out.mkdir()
scratch = out / "system-temp"; scratch.mkdir()
src = Path(__file__).resolve().parents[3] / "xupertv-desktop/bridge"
part = src / "BridgeTempWorkspace.cs"
text = (part if part.is_file() else src/"XuperTvBridge.cs").read_text(encoding="utf-8-sig")
standalone = "    internal static class BridgeTempWorkspace"
if standalone in text:
    body = text[text.index(standalone):text.rindex("\n}")] + "\n"
    body += "private static string GetBridgeTempRoot() { return BridgeTempWorkspace.GetBridgeTempRoot(); }\n"
else:
    start = text.index("        private static string GetBridgeTempRoot(")
    end = text.rindex("\n    }") if part.is_file() else text.index("        private static bool ReadHttpRequest", start)
    body = text[start:end]
bridge = (src / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
line = next(line.strip() for line in bridge.splitlines() if ("string dir = Path.Combine(operations.TempRoot()" in line
                 or "string dir = BridgeTempWorkspace.NextSessionWorkspacePath(operations.TempRoot()" in line))
body += "\nprivate static string Allocate(string root, string sid) { return " + line.split(" = ", 1)[1].replace("operations.TempRoot()", "root") + " }\n"
retirement = (src / "BridgeSessionRetirement.cs").read_text(encoding="utf-8-sig")
body += retirement[retirement.index("        private static void ScheduleRetiredDirectoryCleanup("):
                   retirement.index("        private static void DisposeRetiredProducer(")]
startup = bridge.index("        private void BeginSetup()")
dispatch = bridge.index("                BeginInvoke(", startup)
body += bridge[startup:dispatch] + "            });\n        }\n"
(out/"Probe.cs").write_text("using System; using System.IO; using System.Threading; internal class Probe {\n"+body+"""
    private string localIp, ffmpegPath;
    private string encoderName;
    private static class BridgeLanAddress
    {
        internal static string DetectLanIp() { return "127.0.0.1"; }
    }
    private static class BridgeFfmpegDiscovery
    {
        internal static string FindFfmpeg() { return ""; }
    }
    private static class BridgeEncoderProbe
    {
        internal static string DetectEncoder(string unused) { throw new InvalidOperationException(); }
    }

    private static class ThreadPool
    {
        public static bool QueueUserWorkItem(Action<object> work)
        {
            work(null);
            return true;
        }
    }

    static int Main(string[] args)
    {
        StringComparison comparison = Path.DirectorySeparatorChar == (char)92
            ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;
        if (args.Length != 1 ||
            !String.Equals(Path.GetFullPath(Path.GetTempPath()).TrimEnd(Path.DirectorySeparatorChar),
                           Path.GetFullPath(args[0]), comparison))
        {
            Console.Error.WriteLine("Fixture temporary root escaped isolation");
            return 3;
        }
        string root = GetBridgeTempRoot();
        if (!Directory.Exists(root) || GetBridgeTempRoot() != root) return 1;
        Console.WriteLine("PASS Startup prepares an idempotent temporary root");
        string foreign = Path.Combine(root, "session-00000000000000000000000000000001-0000000000000001");
        Directory.CreateDirectory(foreign);
        string live = Path.Combine(foreign, "seg.ts");
        File.WriteAllText(live, "foreign-live-session");
        string unknown = Path.Combine(root, "unclassified-orphan");
        Directory.CreateDirectory(unknown);
        File.WriteAllText(Path.Combine(unknown, "marker"), "unclassified");
        var starter = new Probe();
        starter.BeginSetup();
        starter.BeginSetup();
        if (!File.Exists(live) || File.ReadAllText(live) != "foreign-live-session" ||
            !File.Exists(Path.Combine(unknown, "marker")))
        {
            Console.WriteLine("FAIL Startup preserves foreign active and unclassified workspaces");
            return 2;
        }
        if (starter.localIp != "127.0.0.1" || starter.ffmpegPath != "" || starter.encoderName != null) return 8;
        Console.WriteLine("PASS Startup preserves foreign active and unclassified workspaces");
        string first = Allocate(root, "same-sid");
        string next = Allocate(root, "same-sid");
        if (first == next || Path.GetDirectoryName(first) != root || Path.GetDirectoryName(next) != root)
        {
            Console.WriteLine("FAIL Reused external SID gets a distinct private workspace");
            return 4;
        }
        Console.WriteLine("PASS Reused external SID gets a distinct private workspace");
        if (Directory.Exists(first) || Directory.Exists(next))
        {
            Console.WriteLine("FAIL Allocating a path created a directory");
            return 9;
        }
        Console.WriteLine("PASS Allocating private paths does not create either directory");
        Directory.CreateDirectory(first);
        Directory.CreateDirectory(next);
        string segment = Path.Combine(next, "seg.ts");
        File.WriteAllText(segment, "successor");
        Action cleanup = null;
        ScheduleRetiredDirectoryCleanup(first, job => cleanup = job);
        if (cleanup == null) return 5;
        cleanup();
        if (Directory.Exists(first) || File.ReadAllText(segment) != "successor") return 6;
        Console.WriteLine("PASS Retirement preserves the successor workspace and its bytes");
        if (File.ReadAllText(live) != "foreign-live-session") return 7;
        Console.WriteLine("PASS Normal retirement preserves the foreign active workspace");
        return 0;
    }
}
""")
(out/"Probe.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
refs = sorted((sdk/"packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
assembly = out/"Probe.dll"
if len(sys.argv) == 4:
    base = Path(sys.argv[3]).resolve(strict=True)
    refs = [base/name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
    assembly = out/"Probe.exe"
env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(out/"home"),
           TMPDIR=str(scratch), TMP=str(scratch), TEMP=str(scratch), DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
dotnet = sdk / ("dotnet.exe" if sys.platform == "win32" else "dotnet")
subprocess.run([dotnet, sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll",
   "-nologo","-langversion:5","-nostdlib+","-target:exe",f"-out:{assembly}",
   *("-r:"+str(r) for r in refs),out/"Probe.cs"],env=env,check=True,timeout=30)
if len(sys.argv) == 4:
    print("COMPILED_NOT_RUN: net48 Bridge workspace characterization")
else:
    subprocess.run([dotnet,assembly,str(scratch)],env=env,check=True,timeout=15)
