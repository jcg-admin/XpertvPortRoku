"""Comprueba el ciclo HTTP del puente en la interfaz de bucle local."""
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from desktop_source_layout import desktop_source_path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = desktop_source_path(ROOT, "bridge")
FIXTURE = r"""
using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Net;
using System.Net.Sockets;
using System.Threading;
using System.Threading.Tasks;
using System.Text.Json;

class LocalBridge {
    class JavaScriptSerializer {
        public string Serialize(object obj) { return JsonSerializer.Serialize(obj); }
    }
    string encoderName="test", localIp="127.0.0.1", activeSid=null, activeDir=null;
    int DefaultPort;
    bool running=true, activeExited=false;
    object procLock=new object();
    void SetStreamLabel(string value) {}
    // STOP STUB
    long KillActiveStream(long? owner=null, string expectedSid=null) {
        if(expectedSid!=null && expectedSid!=activeSid) return -1;
        activeSid=null; activeDir=null;
        return 0;
    }
    // END STOP STUB
    void HandleSession(NetworkStream ns,string payload,string host) {
        if(payload!="{\"test\":true}") throw new Exception("cuerpo");
        activeSid="fixture";
        activeDir=Directory.GetCurrentDirectory();
        SendJson(ns,200,"{\"ok\":true}");
    }

    // METHODS

    void Exchange(TcpListener listener,string route,int expected,string contentType,byte[] expectedBody=null) {
        using(var client=new TcpClient()) {
            client.ReceiveTimeout=3000;
            client.Connect(IPAddress.Loopback,DefaultPort);
            var server=listener.AcceptTcpClient();
            var serving=Task.Run(()=>HandleClient(server));
            using(var stream=client.GetStream()) {
                string payload=route=="POST /session" ? "{\"test\":true}" : "";
                var request=Encoding.ASCII.GetBytes(route+" HTTP/1.1\r\nHost: localhost\r\nContent-Length: "+payload.Length+"\r\n\r\n"+payload);
                stream.Write(request);
                using var received=new MemoryStream();
                stream.CopyTo(received);
                if(!serving.Wait(3000)) throw new Exception("cierre");
                byte[] bytes=received.ToArray();
                string text=Encoding.Latin1.GetString(bytes);
                int split=text.IndexOf("\r\n\r\n", StringComparison.Ordinal);
                var head=text.Substring(0,split);
                var data=bytes[(split+4)..];
                if(!head.StartsWith("HTTP/1.1 "+expected+" ") ||
                   !head.Contains("Content-Type: "+contentType) ||
                   !head.Contains("Content-Length: "+data.Length+"\r\n") ||
                   !head.EndsWith("Connection: close")) throw new Exception("cabecera "+route);
                if(expectedBody!=null && !data.AsSpan().SequenceEqual(expectedBody))
                    throw new Exception("contenido");
                if(contentType=="application/json" && !JsonDocument.Parse(data).RootElement.GetProperty("ok").GetBoolean())
                    throw new Exception("acuse");
                Console.WriteLine(route+" "+expected+" "+contentType+" EOF");
            }
        }
    }
    void Run(){
        var listener=new TcpListener(IPAddress.Loopback,0);
        listener.Start();
        try {
            DefaultPort=((IPEndPoint)listener.LocalEndpoint).Port;
            Exchange(listener,"GET /ping",200,"application/json");
            Exchange(listener,"POST /session",200,"application/json");
            Exchange(listener,"GET /hls/fixture/index.m3u8",200,"application/vnd.apple.mpegurl",File.ReadAllBytes("index.m3u8"));
            Exchange(listener,"GET /hls/fixture/seg.ts",200,"video/mp2t",File.ReadAllBytes("seg.ts"));
            Exchange(listener,"POST /stop",200,"application/json");
            Exchange(listener,"GET /hls/fixture/seg.ts",404,"text/plain");
            Exchange(listener,"GET /ping",200,"application/json");
        } finally { listener.Stop(); }
    }
    static void Main(){ new LocalBridge().Run(); }
}
"""


def main():
    source = SOURCE.read_text()
    methods = []
    read_path = SOURCE.with_name("BridgeHlsFileReads.cs")
    split_reads = read_path.is_file()
    parser_path = SOURCE.with_name("BridgeHttpRequest.cs")
    separate_parser = split_reads and "private static bool ReadHttpRequest(" not in source and parser_path.is_file()
    parser_boundary = ("static Dictionary<string, string> ToStrDict(" if separate_parser
                       else "static bool ReadHttpRequest(")
    read_start = parser_boundary if split_reads else "static string ReadSharedText("
    hls_end = ("static string GetBridgeTempRoot(" if "private static string GetBridgeTempRoot(" in source
               else parser_boundary)
    for start, end in [("void HandleClient(", "void HandleSession("),
                       ("void HandleHlsFile(", "long KillActiveStream(" if "private long KillActiveStream(" in source
                        else hls_end),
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
    response_path = SOURCE.with_name("BridgeHttpResponse.cs")
    if response_path.is_file():
        response = response_path.read_text(encoding="utf-8")
        methods.append(response[response.index("private static bool SendJson("):response.rindex("\n    }")])
    sdk = Path(shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet").resolve()
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sdk.parent / "packs/Microsoft.NETCore.App.Ref"
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder / "Server.cs").write_text(FIXTURE.replace("// METHODS", "\n".join(methods)))
        (folder / "Server.runtimeconfig.json").write_text(json.dumps({"runtimeOptions": {
            "tfm": "net8.0", "framework": {"name": "Microsoft.NETCore.App", "version": "8.0.0"}}}))
        env = dict(os.environ, TMPDIR=tmp, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        (folder / "index.m3u8").write_text("#EXTM3U\n#EXT-X-TARGETDURATION:1\n#EXTINF:1,\nseg.ts\n#EXT-X-ENDLIST\n")
        for command in [
            ["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "sine=frequency=440:duration=1",
             "-c:a", "aac", "-f", "mpegts", "seg.ts"],
            [sdk, compiler, "-nologo", "-out:Server.dll",
             *("-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")), "Server.cs"],
            [sdk, "Server.dll"],
        ]:
            subprocess.run(command, cwd=tmp, env=env, check=True, timeout=30)


if __name__ == "__main__":
    main()
