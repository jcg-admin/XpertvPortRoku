"""R-06. Intercala lecturas completas, retiro de sesión y nueva publicación."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from loopback import FIXTURE, ROOT, SOURCE

BASE = "5650277f8bdb12a88536b7eaa0b4b86912c12211"
RACE = r"""
    Process activeFfmpeg;
    long sessionEpoch;
    TcpListener listener;
    int closed;
    CountdownEvent reads;
    ManualResetEventSlim release = new(false);

    static void Check(bool ok, string name) {
        if (!ok) throw new Exception(name);
    }
    void Pause(string file) {
        if (!file.StartsWith("paused")) return;
        reads.Signal();
        Check(release.Wait(6000), "barrera");
    }

    int Request(string path) {
        using var c = new TcpClient();
        c.ReceiveTimeout = 9000;
        c.Connect(IPAddress.Loopback,DefaultPort);
        var server = listener.AcceptTcpClient();
        var serving = Task.Run(()=>HandleClient(server));
        using var stream = c.GetStream();
        stream.Write(Encoding.ASCII.GetBytes("GET "+path+" HTTP/1.1\r\nHost: localhost\r\n\r\n"));
        using var output = new MemoryStream();
        stream.CopyTo(output);
        Check(serving.Wait(3000), "cierre");
        string text = Encoding.Latin1.GetString(output.ToArray());
        int split = text.IndexOf("\r\n\r\n",StringComparison.Ordinal);
        Check(split>0 && text.Substring(0,split).EndsWith("Connection: close"),"cabecera");
        int size = text.Length-split-4;
        Check(text.Contains("Content-Length: "+size+"\r\n"),"longitud");
        Interlocked.Increment(ref closed);
        return int.Parse(text.Split(' ')[1]);
    }

    int Publish(string sid) {
        string dir = Path.GetFullPath(sid);
        Directory.CreateDirectory(dir);
        var start = new ProcessStartInfo("ffmpeg") { WorkingDirectory=dir, UseShellExecute=false };
        foreach (var arg in new[]{"-v","error","-nostdin","-re","-f","lavfi","-i","sine=frequency=660",
                                 "-t","20","-c:a","aac","-f","hls","-hls_time","0.3","-hls_list_size","0",
                                 "-hls_segment_filename","seg%d.ts","index.m3u8"}) start.ArgumentList.Add(arg);
        var p = Process.Start(start);
        lock(procLock) {activeFfmpeg=p; activeSid=sid; activeDir=dir;}
        Check(SpinWait.SpinUntil(()=>File.Exists(Path.Combine(dir,"index.m3u8")),4000),"lista");
        File.Copy(Path.Combine(dir,"index.m3u8"), Path.Combine(dir,"paused.m3u8"));
        File.Copy(Path.Combine(dir,"seg0.ts"), Path.Combine(dir,"paused.ts"));
        File.WriteAllText(Path.Combine(dir,"empty.m3u8"), "");
        return p.Id;
    }

    void Retire(string sid, int pid) {
        Check(SpinWait.SpinUntil(()=>!Directory.Exists(sid) && !Directory.Exists("/proc/"+pid),3000),"retiro");
    }

    void Run(bool original) {
        ThreadPool.SetMinThreads(32,32);
        listener = new TcpListener(IPAddress.Loopback,0);
        listener.Start();
        DefaultPort = ((IPEndPoint)listener.LocalEndpoint).Port;
        try {
            int id = Publish("s0");
            int empty = Request("/hls/s0/empty.m3u8");
            Console.WriteLine($"lista vacía HTTP {empty}");
            Check(empty==(original ? 200 : 503),"lista vacía");
            for(int i=0;i<6;i++) {
                string sid = "s"+i;
                string next = "s"+(i+1);
                string prefix = "/hls/"+sid+"/";
                long owner = sessionEpoch;
                release.Reset();
                using var barrier = new CountdownEvent(6);
                reads = barrier;
                var pending = Enumerable.Range(0,6).Select(j=>Task.Run(
                    ()=>Request(prefix+(j%2==0 ? "paused.m3u8" : "paused.ts")))).ToArray();
                Check(reads.Wait(5000),"lectura");
                if(i%2==0) {
                    release.Set();
                    Task.WaitAll(pending);
                }
                KillActiveStream();
                int newId = Publish(next);
                KillActiveStream(owner);
                Check(activeSid==next && activeFfmpeg.Id==newId && !activeFfmpeg.HasExited,"dueño");
                release.Set();
                Task.WaitAll(pending);
                int expected = i%2==0 || original ? 200 : 404;
                Check(pending.All(t=>t.Result==expected),"resultado tardío");
                Check(Request(prefix+"index.m3u8")==404,"sesión caducada");
                Check(Request("/hls/"+next+"/seg0.ts")==200,"reemplazo");
                Retire(sid,id);
                id = newId;
                Console.WriteLine($"s{i} seis respuestas HTTP {expected} retiro y reemplazo correctos");
            }
            KillActiveStream();
            Retire("s6",id);
            Check(closed==49,"cantidad");
            Console.WriteLine($"EOF {closed} hijos retirados 7 directorios retirados 7");
        } finally {release.Set(); KillActiveStream(); listener.Stop();}
    }
    static void Main(string[] args) {new LocalBridge().Run(args.Length!=0);}
}
"""


def run(source, original, harness=RACE):
    methods = []
    read_path = SOURCE.with_name("BridgeHlsFileReads.cs")
    split_reads = not original and read_path.is_file()
    parser_path = SOURCE.with_name("BridgeHttpRequest.cs")
    separate_parser = split_reads and "private static bool ReadHttpRequest(" not in source and parser_path.is_file()
    parser_boundary = ("static Dictionary<string, string> ToStrDict(" if separate_parser
                       else "static bool ReadHttpRequest(")
    read_start = parser_boundary if split_reads else "static string ReadSharedText("
    hls_end = ("static string GetBridgeTempRoot(" if "private static string GetBridgeTempRoot(" in source
               else parser_boundary)
    for start, end in [("void HandleClient(", "void HandleSession("),
                       ("void HandleHlsFile(", hls_end),
                       (read_start, "static Dictionary<string, string> ToStrDict(")]:
        methods.append(source[source.index("private " + start):source.index("private " + end)])
    connection = SOURCE.with_name("BridgeClientConnection.cs")
    if "BridgeClientConnection.Run(" in source and connection.is_file():
        module = connection.read_text(encoding="utf-8-sig")
        methods.append(module[module.index("    internal static class BridgeClientConnection"):module.rindex("\n}")])
    if separate_parser:
        parser = parser_path.read_text(encoding="utf-8-sig")
        methods.append(parser[parser.index("private static bool ReadHttpRequest("):parser.rindex("\n    }")])
    if split_reads:
        reads = read_path.read_text(encoding="utf-8")
        standalone = "    internal static class BridgeHlsFileReads"
        if standalone in reads:
            methods.append(reads[reads.index(standalone):reads.rindex("\n}")])
        else:
            methods.append(reads[reads.index("private static string ReadSharedText("):reads.rindex("\n    }")])
    retirement = SOURCE.with_name("BridgeSessionRetirement.cs")
    if not original and retirement.is_file():
        retirement_source = retirement.read_text(encoding="utf-8")
        methods.append(retirement_source[retirement_source.index("private long KillActiveStream("):
                                         retirement_source.rindex("\n    }")])
    for marker in ("body = ReadSharedText(full);", "data = ReadSharedBytes(full);"):
        if methods[1].count(marker) != 1:
            raise RuntimeError("Revisar el marcador de sincronización")
        methods[1] = methods[1].replace(marker, marker+" Pause(file);")
    setup = FIXTURE.split("// STOP STUB")[0] + FIXTURE.split("// END STOP STUB")[1].split("// METHODS")[0]
    code = "using System.Diagnostics; using System.Linq;\n" + setup + "\n".join(methods) + harness
    print(BASE if original else "actual", hashlib.sha256(code.encode()).hexdigest(), flush=True)
    sdk = Path(shutil.which("dotnet")).resolve()
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sdk.parent / "packs/Microsoft.NETCore.App.Ref"
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder / "Race.cs").write_text(code)
        (folder / "Race.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        env = dict(os.environ, TMPDIR=tmp, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        subprocess.run([sdk, compiler, "-nologo", "-out:Race.dll",
                        *("-r:" + str(d) for d in refs.glob("8.*/ref/net8.0/*.dll")), "Race.cs"],
                       cwd=tmp, env=env, check=True, timeout=30)
        subprocess.run([sdk, "Race.dll", *(["original"] if original else [])], cwd=tmp,
                       env=env, check=True, timeout=70)


if __name__ == "__main__":
    run(subprocess.check_output(["git", "show", BASE+":"+SOURCE.relative_to(ROOT).as_posix().replace("xupertv-roku", "XuperTV Roku vmanguangua fixed", 1)],
                                cwd=ROOT, text=True), True)
    run(SOURCE.read_text(), False)
