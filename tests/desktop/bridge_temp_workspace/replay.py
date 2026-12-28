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
start = text.index("        private static string GetBridgeTempRoot(")
end = text.rindex("\n    }") if part.is_file() else text.index("        private static bool ReadHttpRequest", start)
body = text[start:end]
bridge = (src / "XuperTvBridge.cs").read_text(encoding="utf-8-sig")
line = next(line.strip() for line in bridge.splitlines() if "string dir = Path.Combine(operations.TempRoot()" in line)
body += "\nprivate static string Allocate(string root, string sid) { return " + line.split(" = ", 1)[1].replace("operations.TempRoot()", "root") + " }\n"
retirement = (src / "BridgeSessionRetirement.cs").read_text(encoding="utf-8-sig")
body += retirement[retirement.index("        private static void ScheduleRetiredDirectoryCleanup("):
                   retirement.index("        private static void DisposeRetiredProducer(")]
(out/"Probe.cs").write_text("using System; using System.IO; using System.Threading; internal class Probe {\n"+body+"""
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
        string nested = Path.Combine(root, "old", "nested");
        Directory.CreateDirectory(nested);
        File.WriteAllText(Path.Combine(nested, "seg.ts"), "retired");
        string keep = Path.Combine(root, "keep.txt");
        File.WriteAllText(keep, "keep");
        CleanupOldTempDirs();
        CleanupOldTempDirs();
        if (Directory.GetDirectories(root).Length != 0 || File.ReadAllText(keep) != "keep")
            return 2;
        Console.WriteLine("PASS Startup cleanup removes nested session directories and preserves the root");
        string first = Allocate(root, "same-sid");
        string next = Allocate(root, "same-sid");
        if (first == next || Path.GetDirectoryName(first) != root || Path.GetDirectoryName(next) != root)
        {
            Console.WriteLine("FAIL Reused external SID gets a distinct private workspace");
            return 4;
        }
        Console.WriteLine("PASS Reused external SID gets a distinct private workspace");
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
        CleanupOldTempDirs();
        if (Directory.Exists(next) || !File.Exists(keep)) return 7;
        Console.WriteLine("PASS Startup scavenger still recognizes private workspaces");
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
