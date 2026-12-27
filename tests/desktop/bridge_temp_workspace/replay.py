"""Verifica la raíz temporal Bridge con las rutinas reales, sin iniciar el producto."""
from pathlib import Path
import os, subprocess, sys

if len(sys.argv) != 3:
    raise SystemExit("Usage: replay.py DOTNET_SDK NEW_OUTPUT_DIR")
sdk, out = (Path(value).resolve() for value in sys.argv[1:])
out.mkdir()
scratch = out / "system-temp"; scratch.mkdir()
src = Path(__file__).resolve().parents[3] / "xupertv-desktop/bridge"
part = src / "BridgeTempWorkspace.cs"
text = (part if part.is_file() else src/"XuperTvBridge.cs").read_text(encoding="utf-8-sig")
start = text.index("        private static string GetBridgeTempRoot(")
end = text.rindex("\n    }") if part.is_file() else text.index("        private static bool ReadHttpRequest", start)
body = text[start:end]
(out/"Probe.cs").write_text("using System; using System.IO; internal class Probe {\n"+body+"""
    static int Main()
    {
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
        return 0;
    }
}
""")
(out/"Probe.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
refs = sdk/"packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0"
env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(out/"home"),
           TMPDIR=str(scratch), DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
subprocess.run([sdk/"dotnet", sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll",
   "-nologo","-langversion:5","-nostdlib+","-target:exe",f"-out:{out/'Probe.dll'}",
   *("-r:"+str(r) for r in sorted(refs.glob("*.dll"))),out/"Probe.cs"],env=env,check=True,timeout=30)
subprocess.run([sdk/"dotnet",out/"Probe.dll"],env=env,check=True,timeout=15)
