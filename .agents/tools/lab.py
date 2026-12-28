"""WS23 · Lotes de clientes concurrentes y procesos sintéticos en Linux."""
import argparse
import hashlib
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from loopback import FIXTURE, ROOT, SOURCE

BASE = "d0209804e317fe05762c0e704623d83b21ffddd8"
LAB = r"""
    Process activeFfmpeg;
    long sessionEpoch;
    TcpListener listener;
    int exchanges;
    ManualResetEventSlim waiting = new(false);

    static void Check(bool ok, string name) {
        if (!ok) throw new Exception(name);
    }

    static int Sample(string stage) {
        var entries = Directory.GetFiles("/proc/self/fd");
        int sockets = entries.Count(f => new FileInfo(f).LinkTarget?.StartsWith("socket:") == true);
        var groups = entries.Select(f => new FileInfo(f).LinkTarget).GroupBy(target =>
            target == null ? "closed" : target.StartsWith("socket:") ? "socket" :
            target.StartsWith("pipe:") ? "pipe" : target.StartsWith("anon_inode:") ? "anonymous" :
            target.EndsWith(".dll") ? "assembly" : target.Contains("/cycle") ? "session" : "other");
        var types = string.Join(" ", groups.OrderBy(g => g.Key).Select(g => g.Key+"="+g.Count()));
        if (stage == "reposo") Check(!groups.Any(g => g.Key == "session"), "archivo pendiente");
        using var self = Process.GetCurrentProcess();
        Console.WriteLine($"{stage} fd={entries.Length} sockets={sockets} rssKiB={self.WorkingSet64/1024} heapKiB={GC.GetTotalMemory(false)/1024} {types}");
        return sockets;
    }

    void Exchange(string route, int status, byte[] expected = null) {
        using var client = new TcpClient();
        client.ReceiveTimeout = 7000;
        client.Connect(IPAddress.Loopback, DefaultPort);
        var server = listener.AcceptTcpClient();
        var serving = Task.Run(() => HandleClient(server));
        using var stream = client.GetStream();
        stream.Write(Encoding.ASCII.GetBytes(route+" HTTP/1.1\r\nHost: localhost\r\nContent-Length: 0\r\n\r\n"));
        using var response = new MemoryStream();
        stream.CopyTo(response);
        Check(serving.Wait(3000), "cierre del servidor");
        var bytes = response.ToArray();
        string text = Encoding.Latin1.GetString(bytes);
        int split = text.IndexOf("\r\n\r\n", StringComparison.Ordinal);
        Check(split > 0 && text.StartsWith($"HTTP/1.1 {status} "), route);
        var body = bytes.AsSpan(split+4);
        Check(text.Substring(0,split).EndsWith("Connection: close") &&
              text.Contains($"Content-Length: {body.Length}\r\n"), "longitud y cierre");
        if (expected != null) Check(body.SequenceEqual(expected), "segmento");
        Interlocked.Increment(ref exchanges);
    }

    void Cycle(int cycle, bool regression) {
        string sid = $"cycle{cycle}";
        string dir = Path.GetFullPath(sid);
        Directory.CreateDirectory(dir);
        var info = new ProcessStartInfo("ffmpeg") { WorkingDirectory=dir, UseShellExecute=false };
        foreach (string arg in new[]{"-v","error","-nostdin","-re","-f","lavfi","-i","sine=frequency=880",
                                      "-t","12","-c:a","aac","-f","hls","-hls_time","0.4","-hls_list_size","0",
                                      "-hls_segment_filename","seg%d.ts","index.m3u8"}) info.ArgumentList.Add(arg);
        var proc = Process.Start(info);
        var id = proc.Id;
        lock (procLock) {
            activeDir = dir;
            activeSid = sid;
            activeFfmpeg = proc;
        }
        string manifest = Path.Combine(dir,"index.m3u8");
        Check(SpinWait.SpinUntil(() => File.Exists(manifest), 5000), "primer segmento");
        byte[] data = File.ReadAllBytes(Path.Combine(dir,"seg0.ts"));
        Check(data.Length > 0 && !proc.HasExited, "FFmpeg activo");
        Console.WriteLine($"ciclo={cycle} ffmpegKiB={proc.WorkingSet64/1024}");
        string prefix = $"GET /hls/{sid}/";
        waiting.Reset();
        Task pending = Task.Run(() => Exchange(prefix+"pending.ts",404));
        Check(waiting.Wait(3000), "solicitud pendiente");
        Parallel.Invoke(
            () => Exchange(prefix+"seg0.ts",200,data),
            () => Exchange(prefix+"seg0.ts",200,data),
            () => Exchange(prefix+"index.m3u8",200),
            () => Exchange("GET /ping",200));
        Sample("durante");
        var watch = Stopwatch.StartNew();
        Exchange("POST /stop",200);
        var ack = watch.ElapsedMilliseconds;
        Check(pending.Wait(6000), "retiro de espera");
        var elapsed = watch.ElapsedMilliseconds;
        Check(SpinWait.SpinUntil(() => !Directory.Exists(dir) && !Directory.Exists("/proc/"+id), 2500), "retiro de sesión");
        Check(activeFfmpeg == null && activeSid == null && activeDir == null, "estado");
        Exchange(prefix+"seg0.ts",404);
        Exchange("GET /ping",200);
        Console.WriteLine($"acuseMs={ack} finEsperaMs={elapsed} hijosPendientes=0 temporales=0");
        if (!regression) Check(elapsed < 2500, "espera de segmento tras detener");
    }

    void Run(bool regression, int cycles) {
        ThreadPool.SetMinThreads(16,16);
        listener = new TcpListener(IPAddress.Loopback,0);
        listener.Start();
        DefaultPort = ((IPEndPoint)listener.LocalEndpoint).Port;
        int before = 0;
        try {
            Exchange("GET /ping",200);
            before = Sample("inicial");
            for(int i=0; i<cycles; i++) {
                Cycle(i, regression);
                Check(Sample("reposo")==before, "sockets pendientes");
            }
        } finally {
            KillActiveStream();
            listener.Stop();
        }
        Check(Sample("final")==before-1, "listener");
        Check(exchanges==1+8*cycles, "intercambios");
        Console.WriteLine($"intercambios={exchanges} EOF={exchanges} ciclos={cycles}");
    }
    static void Main(string[] args) { new LocalBridge().Run(args.Length>1, int.Parse(args[0])); }
}
"""


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--baseline", action="store_true")
    args.add_argument("--cycles", type=int, default=3)
    options = args.parse_args()
    historical, cycles = options.baseline, options.cycles
    if not 1 <= cycles <= 500:
        args.error("Usar entre 1 y 500 ciclos")
    source = (subprocess.check_output(["git", "show", BASE + ":" + SOURCE.relative_to(ROOT).as_posix()],
                                      cwd=ROOT, text=True) if historical else SOURCE.read_text())
    methods = []
    read_path = SOURCE.with_name("BridgeHlsFileReads.cs")
    split_reads = not historical and read_path.is_file()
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
    if not historical and retirement.is_file():
        retirement_source = retirement.read_text(encoding="utf-8")
        methods.append(retirement_source[retirement_source.index("private long KillActiveStream("):
                                         retirement_source.rindex("\n    }")])
    # Notificar el primer ciclo de espera sin alterar sus condiciones.
    marker = "Thread.Sleep(40);"
    if methods[1].count(marker) != 1:
        raise ValueError("Revisar instrumentación de HandleHlsFile")
    methods[1] = methods[1].replace(marker, "waiting.Set(); " + marker)
    setup = FIXTURE.split("// STOP STUB")[0] + FIXTURE.split("// END STOP STUB")[1].split("// METHODS")[0]
    code = "using System.Diagnostics; using System.Linq;\n" + setup + "\n".join(methods) + LAB
    print("WS23", BASE if historical else "actual", hashlib.sha256(code.encode()).hexdigest(), flush=True)
    sdk = Path(shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet").resolve()
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sdk.parent / "packs/Microsoft.NETCore.App.Ref"
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder / "Lab.cs").write_text(code)
        (folder / "Lab.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        env = dict(os.environ, TMPDIR=tmp, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        subprocess.run([sdk, compiler, "-nologo", "-out:Lab.dll",
                        *("-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")), "Lab.cs"],
                       cwd=tmp, env=env, check=True, timeout=30)
        run = subprocess.run([sdk, "Lab.dll", str(cycles), *(["baseline"] if historical else [])],
                             cwd=tmp, env=env, check=True, text=True, stdout=subprocess.PIPE, timeout=15 + 10 * cycles)
        print(run.stdout, end="")
        waits = [int(ms) for ms in re.findall(r"finEsperaMs=(\d+)", run.stdout)]
        if len(waits) != cycles:
            raise ValueError("Faltan mediciones")
        failures = sum(ms >= 2500 for ms in waits)
        print(f"R-03 esperas fuera del contrato de 2500 ms: {failures}/{cycles}")
        return int(bool(failures))


if __name__ == "__main__":
    raise SystemExit(main())
