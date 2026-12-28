"""Verifica búsqueda de FFmpeg con archivos inertes; no ejecuta ninguno."""
from pathlib import Path
import os, subprocess, sys

if len(sys.argv) not in (3, 4):
    raise SystemExit("Usage: replay.py DOTNET_SDK NEW_OUTPUT_DIR [NET48_REFERENCES]")
sdk, out = (Path(value).resolve() for value in sys.argv[1:3])
out.mkdir()
scratch = out / "system-temp"; scratch.mkdir()
src = Path(__file__).resolve().parents[3] / "xupertv-desktop/bridge"
part = src / "BridgeFfmpegDiscovery.cs"
text = (part if part.is_file() else src/"XuperTvBridge.cs").read_text(encoding="utf-8-sig")
access = "internal" if "internal static class BridgeFfmpegDiscovery" in text else "private"
start = text.index("        " + access + " static string FindFfmpeg(")
end = text.rindex("\n    }") if part.is_file() else text.index("        private static string DetectEncoder", start)
body = text[start:end]
(out/"Probe.cs").write_text("using System; using System.IO; internal class Probe {\n"+body+"""
    static int Main()
    {
        string adjacent = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "ffmpeg.exe");
        string first = Directory.CreateDirectory("first").FullName;
        string second = Directory.CreateDirectory("second").FullName;
        string firstExe = Path.Combine(first, "ffmpeg.exe");
        string secondExe = Path.Combine(second, "ffmpeg.exe");
        File.WriteAllText(adjacent, "inert");
        File.WriteAllText(firstExe, "inert");
        File.WriteAllText(secondExe, "inert");
        Environment.SetEnvironmentVariable("PATH", ";  " + first + "  ;" + second);
        if (FindFfmpeg() != adjacent) return 1;
        Console.WriteLine("PASS Adjacent FFmpeg wins over configured search path");
        File.Delete(adjacent);
        if (FindFfmpeg() != firstExe) return 2;
        Console.WriteLine("PASS First configured directory wins with surrounding whitespace");
        File.Delete(firstExe);
        if (FindFfmpeg() != secondExe) return 3;
        Console.WriteLine("PASS Search continues to second directory when first file is absent");
        return 0;
    }
}
""")
(out/"Probe.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
refs = sorted((sdk/"packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
assembly = out/"Probe.dll"
if len(sys.argv) == 4:
    refs = [Path(sys.argv[3]).resolve(strict=True)/name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
    assembly = out/"Probe.exe"
env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(out/"home"),
           TMPDIR=str(scratch), DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
subprocess.run([sdk/"dotnet", sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll",
   "-nologo","-langversion:5","-nostdlib+","-target:exe",f"-out:{assembly}",
   *("-r:"+str(r) for r in refs),out/"Probe.cs"],env=env,check=True,timeout=30)
if len(sys.argv) == 4:
    print("COMPILED_NOT_RUN: net48 FFmpeg discovery characterization")
else:
    subprocess.run([sdk/"dotnet",assembly],env=env,cwd=scratch,check=True,timeout=15)
