"""D-05. Ejecuta los ciclos de sesión y espera con un reloj determinista."""
import os
import sys
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

from desktop_source_layout import desktop_source_path
from project_management_source_paths import HISTORICAL_APP
from roku.source_locator import BRIDGE_TASK, current_product

ROOT = Path(__file__).resolve().parents[2]
SDK = shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
historical = "--baseline" in sys.argv
if historical:
    locator = f"{HISTORICAL_APP}/installer/XuperTvBridge.cs"
    CS = subprocess.check_output(["git", "show", f"{BASE}:{locator}"], cwd=ROOT, text=True)
else:
    CS = desktop_source_path(ROOT, "bridge").read_text()
ROKU = current_product(ROOT, BRIDGE_TASK).read_text(encoding="utf-8")
CLIENT = int(re.search(r"msg = wait\((\d+), port\)", ROKU.split('if act = "session"')[1])[1])


def excerpt(start, end):
    i = CS.index(start)
    return CS[i:CS.index(end, i)]


# La red, el sistema de archivos, el reloj y los procesos son dobles.
PROGRAM = """
using System;
using System.Collections.Generic;
class Case {
    int ms, starts, code, afterStop, activeExitCode;
    bool activeExited, lostNew, running=true;
    string mode, activeSid, activeDir, activeTitle;
    object procLock=new object(), ns=null;
    Process activeFfmpeg;
    class Process {
        public bool HasExited;
        public void Kill() { HasExited=true; }
        public void WaitForExit(int n) {}
        public void Dispose() {}
    }
    class ThreadPool { public static bool QueueUserWorkItem(Action<object> f) { return true; } }
    class Directory {
        public static void CreateDirectory(string path) {}
        public static bool Exists(string path)=>false;
        public static void Delete(string path, bool recursive) {}
    }
    class FileInfo {
        public FileInfo(string path) {}
        public long Length=>4096;
    }
    string GetBridgeTempRoot()=>"tmp";
    string ReadSharedText(string p)=>"#EXTINF:2,\\nseg.ts";
    string Serialize(object x)=>"ok";
    void SendJson(object o,int status,string data) { code=status; }
    void Log(string s) {}
    void SetStreamLabel(string s, Func<bool> current) {}
    bool Exists(string p)=>mode=="fast" || (mode=="late" && ms>=20000);
    void Tick(int n) {
        ms+=n;
        if(ms!=120) return;
        if(mode=="stop" || mode=="replace") {
            KillActiveStream();
            if(mode=="replace") {
                activeSid="new";
                activeFfmpeg=new Process();
            } else activeExited=true;
        }
        if(mode=="shutdown") running=false;
    }
    void Run() {
        string encoderName="h264_qsv", title="demo", reqHost="local", localIp="local";
        int startSec=0, DefaultPort=0;
        var urls=new List<string>{"a","b","c","d"};
        var sources=urls.ConvertAll(url => new { Url=url, Headers=new Dictionary<string,string>() });
        var headerList=new List<Dictionary<string,string>>();
        var defaultHeaders=new Dictionary<string,string>();
        // SESSION
    private bool LaunchTranscode(string sid,string dir,string title,string srcUrl,
                                 Dictionary<string,string> hdrs,string enc,int startSec) {
        KillActiveStream();
        starts++;
        if(ms>=120) afterStop++;
        string m3u8Path="m";
        Process proc=new Process();
        // ASSIGN
        // WAIT
    // KILL
    public static void Main() {
        foreach(var name in new[]{"fast","late","timeout","stop","replace","shutdown"}) {
            var c=new Case { mode=name };
            c.Run();
            Console.WriteLine($"{name} {c.ms} {c.starts} {c.code} {c.afterStop} {c.lostNew}");
        }
    }
}
"""
if historical:
    session = excerpt("string[] encodersToTry =", "private bool LaunchTranscode")
    assign = excerpt("lock (procLock)\n            {\n                activeFfmpeg = proc;", "string ffLogPath")
    wait = excerpt("string firstSegPath =", "private void HandleHlsFile")
    kill = excerpt("private void KillActiveStream()", "private static string GetBridgeTempRoot")
    program = (PROGRAM.replace("// SESSION", session.replace("ser.Serialize", "Serialize"))
               .replace("// ASSIGN", assign)
               .replace("// WAIT", wait.replace("DateTime.UtcNow", "DateTime.UnixEpoch.AddMilliseconds(ms)")
                        .replace("File.Exists", "Exists"))
               .replace("// KILL", kill.replace("pToKill = activeFfmpeg;",
                        'if(activeSid=="new") lostNew=true; pToKill = activeFfmpeg;'))
               .replace("Thread.Sleep", "Tick").replace("Path.Combine", "System.IO.Path.Combine"))
else:
    # Compilar el método completo de arranque con un proceso falso.
    session = """
        long? admissionEpoch = null;
        var operations = new SessionOperations {
            Log = Log, Label = SetStreamLabel, Probe = ProbeAudioTracks,
            Launch = LaunchTranscode, TempRoot = () =>
                mode == "cancel-probe" ? RetiredWorkspace() : GetBridgeTempRoot(),
            ResponseElapsedMilliseconds = _ => ms
        };
    """ + excerpt("Stopwatch budget =", "private void HandleHlsFile")
    operations = excerpt("internal sealed class SessionOperations",
                         "private void HandleSession(")
    retirement = desktop_source_path(ROOT, "bridge").with_name("BridgeSessionRetirement.cs")
    if retirement.is_file():
        retirement_source = retirement.read_text(encoding="utf-8")
        kill = retirement_source[retirement_source.index("private long KillActiveStream("):
                                 retirement_source.rindex("\n    }")]
    else:
        kill = excerpt("private long KillActiveStream(", "private static string GetBridgeTempRoot")
    lifecycle = retirement.with_name("BridgeFfmpegLifecycle.cs")
    if lifecycle.is_file():
        callbacks = lifecycle.read_text(encoding="utf-8")
        member = "private static ProcessStartInfo BuildTranscodeStartInfo("
        if member not in callbacks:
            member = "private void ObserveTranscodeExit("
        session += callbacks[callbacks.index(member):callbacks.rindex("\n    }")]
    policy_source = retirement.with_name("BridgeSessionPolicy.cs").read_text(encoding="utf-8")
    standalone = "    internal static class BridgeSessionPolicy"
    if standalone in policy_source:
        policy = policy_source[policy_source.index(standalone):policy_source.rindex("\n}")]
    else:
        policy = policy_source[policy_source.index("private static bool IsCurrentOwner("):
                               policy_source.rindex("\n    }")]
    readiness_source = retirement.with_name("BridgeHlsReadiness.cs").read_text(encoding="utf-8")
    readiness = readiness_source[readiness_source.index("internal static class BridgeHlsReadiness"):]
    program = (PROGRAM[:PROGRAM.index("// SESSION")] + session + kill + policy
               + operations + PROGRAM[PROGRAM.index("public static void Main()"):] + readiness)
    program = (program.replace("using System;", "using System; using System.Text; using System.Diagnostics;\nusing System.IO; using System.Globalization; using System.Threading;")
               .replace("class Process {", """
    long sessionEpoch;
    string ffmpegPath="fake", audioHints="";
    int probeCount;
    string RetiredWorkspace() {
        throw new InvalidOperationException("Retired session prepared a workspace");
    }
    string ProbeAudioTracks(string url, Dictionary<string,string> h, string hints, long o, Stopwatch b) {
        if (mode=="cancel-probe") {
            if (++probeCount!=1) throw new InvalidOperationException("Retired session probed again");
            KillActiveStream();
        }
        return "-map 0:a?";
    }
    string BuildTranscodeArguments(string dir, string url, Dictionary<string,string> headers,
                                   string encoder, int startSec, string audio) => "";
    class Process {
        public ProcessStartInfo StartInfo;
        public bool EnableRaisingEvents;
        public Action<object, DataReceivedEventArgs> ErrorDataReceived;
        public Action<object, EventArgs> Exited;
        public int ExitCode=>0;
        public void BeginErrorReadLine() {}
    """)
               .replace("void Log(string s) {}", """
    int startupTimeouts;
    void Log(string message) {
        if (!message.StartsWith("Timeout esperando primer segmento", StringComparison.Ordinal)) return;
        startupTimeouts++;
        if (mode=="stop" || mode=="replace" || mode=="shutdown")
            throw new InvalidOperationException("Cancellation was logged as startup timeout");
    }
""")
               .replace("public static void Main() {", """public static void Main() {
        var early = new Case { mode="ready-before-boundary" };
        early.activeFfmpeg=new Process();
        if (!early.WaitForInitialHlsSegment(early.activeFfmpeg, early.sessionEpoch,
            Stopwatch.StartNew(), "playlist", "segment", "synthetic"))
            throw new InvalidOperationException("Ready HLS within the local deadline was rejected");
        Console.WriteLine("Ready read just before the local deadline can publish");
        var lastMoment = new Case { mode="ready-at-boundary" };
        lastMoment.activeFfmpeg=new Process();
        bool accepted = lastMoment.WaitForInitialHlsSegment(lastMoment.activeFfmpeg,
            lastMoment.sessionEpoch, Stopwatch.StartNew(), "playlist", "segment", "synthetic");
        if (accepted)
            throw new InvalidOperationException("HLS readiness observed at the local deadline was accepted");
        Console.WriteLine("Ready read crossing the local deadline cannot publish");""")
               .replace("c.Run();", """c.Run();
            if (name=="timeout" && c.startupTimeouts==0)
                throw new InvalidOperationException("Active timeout no longer emits diagnostics");""")
               .replace("proc.Start();", "starts++; if(ms>=120) afterStop++; if(mode==\"fail\") throw new Exception();")
               .replace('new[]{"fast"', 'new[]{"cancel-probe","fail","fast"')
               .replace("pToKill = activeFfmpeg;", 'if(activeSid=="new") lostNew=true; pToKill = activeFfmpeg;')
               .replace("ser.Serialize", "Serialize").replace("budget.ElapsedMilliseconds", "ms")
               .replace("BridgeTempWorkspace.NextSessionWorkspaceName()", "Guid.NewGuid().ToString()")
               .replace("BridgeTempWorkspace.NextSessionWorkspacePath(operations.TempRoot())",
                        "Path.Combine(operations.TempRoot(), Guid.NewGuid().ToString())")
               .replace("BridgeEncoderArguments.BuildTranscodeArguments(", "BuildTranscodeArguments(")
               .replace("BridgeHlsFileReads.ReadSharedText(", "ReadSharedText(")
               .replace("BridgeHlsReadiness.IsReadable(txt, firstSegPath)",
                        "IsHlsReady(txt, new FileInfo(firstSegPath).Length)")
               .replace('mode=="fast" ||', 'mode=="fast" || mode=="ready-at-boundary" || mode=="ready-before-boundary" ||')
               .replace("ReadSharedText(string p)=>", 'ReadSharedText(string p) { if(mode=="ready-at-boundary") ms=14000; if(mode=="ready-before-boundary") ms=13999; return ')
               .replace(r'seg.ts";', r'seg.ts"; }')
               .replace("File.Exists", "Exists").replace("Thread.Sleep(120)", "Tick(120)")
               .replace(r"#EXTINF:2,\nseg.ts", r"#EXTM3U\n#EXTINF:2,\nseg_00000.ts")
               .replace("void SendJson(object o,int status,string data) { code=status; }",
                        "bool SendJson(object o,int status,string data,Func<bool> current=null) "
                        "{ if(current!=null && !current()) return false; code=status; return true; }")
               .replace("Path.Combine", "System.IO.Path.Combine"))
with tempfile.TemporaryDirectory() as tmp:
    Path(tmp, "Program.cs").write_text(program)
    runtime = Path(SDK).resolve()
    compiler = runtime.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = runtime.parent / "packs/Microsoft.NETCore.App.Ref"
    libraries = ["-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")]
    env = dict(os.environ, TMPDIR=tmp, DOTNET_CLI_TELEMETRY_OPTOUT="1")
    Path(tmp, "Fixture.runtimeconfig.json").write_text(
        '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
    subprocess.run([runtime, compiler, "-nologo", "-out:Fixture.dll", *libraries,
                    "Program.cs"], cwd=tmp, env=env, check=True)
    result = subprocess.run([runtime, "Fixture.dll"], cwd=tmp, env=env,
                            stdout=subprocess.PIPE, text=True, timeout=50)
    print("Cliente (ms)", CLIENT)
    print("Caso ms intentos HTTP iniciosDesde120ms eliminaReemplazo")
    print(result.stdout, end="")
    result.check_returncode()
    expected = [
        "fast 0 1 200 0 False", "late 20040 2 200 1 False",
        "timeout 84240 6 502 5 False", "stop 70320 6 502 5 False",
        "replace 84240 6 502 5 True", "shutdown 120 6 502 5 False",
    ] if historical else [
        "Ready read just before the local deadline can publish",
        "Ready read crossing the local deadline cannot publish",
        "cancel-probe 0 0 0 0 False", "fail 0 6 502 0 False", "fast 0 1 200 0 False", "late 15600 2 502 1 False",
        "timeout 15600 2 502 1 False", "stop 120 1 0 0 False",
        "replace 120 1 0 0 False", "shutdown 120 1 0 0 False",
    ]
    if CLIENT != 18000 or result.stdout.splitlines() != expected:
        raise AssertionError("Cambió el comportamiento observado de D-05")
