"""Genera un arnés CoreCLR de la fuente mantenible; no ejecuta EXE históricos."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[3]
SOURCE = ROOT / 'XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs'
HEADER = r'''
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
class LocalBridge {
    class JavaScriptSerializer {
        public string Serialize(object o) => JsonSerializer.Serialize(o);
        static object Convert(JsonElement e) {
            switch(e.ValueKind) {
                case JsonValueKind.Object:
                    var d=new Dictionary<string,object>();
                    foreach(var p in e.EnumerateObject()) d[p.Name]=Convert(p.Value);
                    return d;
                case JsonValueKind.Array:
                    var a=new ArrayList();
                    foreach(var x in e.EnumerateArray()) a.Add(Convert(x));
                    return a;
                case JsonValueKind.Null: return null;
                case JsonValueKind.String: return e.GetString();
                default: return e.ToString();
            }
        }
        public T Deserialize<T>(string s) {
            using var doc=JsonDocument.Parse(s);
            return (T)Convert(doc.RootElement);
        }
    }
    static string fixtureRoot;
    string encoderName="libx264", localIp="127.0.0.1";
    string activeSid, activeDir, activeTitle, ffmpegPath="ffmpeg";
    int DefaultPort, activeExitCode;
    long sessionEpoch;
    volatile bool running=true, activeExited;
    Process activeFfmpeg;
    readonly object procLock=new object();
    readonly ManualResetEventSlim accepted=new(false), release=new(false);
    void Log(string value) { Console.WriteLine(value); }
    void SetStreamLabel(string value) {}
    void BeforeResponse() {
        accepted.Set();
        if(!release.Wait(5000)) throw new Exception("barrera de respuesta");
    }
'''
TAIL = r'''
    static void Check(bool condition,string message) {
        if(!condition) throw new Exception(message);
    }
    void Run(string fixture) {
        using var listener=new TcpListener(IPAddress.Loopback,0);
        listener.Start(); DefaultPort=((IPEndPoint)listener.LocalEndpoint).Port;
        Task serving=null; int pid=-1; string sid=null, dir=null;
        try {
            using(var client=new TcpClient()) {
                client.Connect(IPAddress.Loopback,DefaultPort);
                var server=listener.AcceptTcpClient();
                serving=Task.Run(()=>HandleClient(server));
                var body=JsonSerializer.Serialize(new {url=fixture,title="synthetic"});
                var raw=Encoding.UTF8.GetBytes(body);
                var head=Encoding.ASCII.GetBytes("POST /session HTTP/1.1\r\nHost: 127.0.0.1:"+DefaultPort+"\r\nContent-Length: "+raw.Length+"\r\n\r\n");
                var stream=client.GetStream(); stream.Write(head); stream.Write(raw);
                Check(accepted.Wait(20000),"no alcanzó publicación: fixture/toolchain");
                lock(procLock) {sid=activeSid; dir=activeDir; pid=activeFfmpeg.Id;}
                Check(!String.IsNullOrEmpty(sid),"SID publicado");
                client.LingerState=new LingerOption(true,0);
            }
            release.Set(); Check(serving.Wait(5000),"fin de HandleClient");
            // Sin SID recibido no se envía stop global. Observar si quedó dueño.
            lock(procLock) {
                Console.WriteLine("orphan="+(activeSid==sid && activeFfmpeg!=null));
                Check(activeSid!=sid || activeFfmpeg==null,"RED_X01: productor sigue asociado sin SID recibido");
            }
        } finally {
            release.Set(); if(serving!=null) serving.Wait(5000);
            KillActiveStream(); listener.Stop();
            if(dir!=null) Check(SpinWait.SpinUntil(()=>!Directory.Exists(dir),4000),"limpieza directorio");
            if(pid>0) Check(SpinWait.SpinUntil(()=>!Directory.Exists("/proc/"+pid),4000),"limpieza hijo");
        }
    }
    static void Main(string[] args) {fixtureRoot=args[1]; new LocalBridge().Run(args[0]);}
}
'''


def generate():
    source = SOURCE.read_text()
    start = source.index('        private sealed class AudioTrack')
    end = source.index('        private void BtnFirewall_Click(')
    methods = source[start:end]
    edits = {'SendJson(ns, 200, okJson);': 'BeforeResponse(); SendJson(ns, 200, okJson);',
             'Path.Combine(Path.GetTempPath(), "XuperTvBridge")': 'fixtureRoot'}
    for old, new in edits.items():
        assert methods.count(old) == 1, old
        methods = methods.replace(old, new)
    return HEADER + methods + TAIL, edits


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    code, edits = generate()
    args.output.write_text(code)
    sdk = shutil.which('dotnet')
    print(json.dumps({'source_sha256': hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                      'generated_sha256': hashlib.sha256(code.encode()).hexdigest(),
                      'instrumentation': list(edits), 'dotnet': sdk,
                      'execution': 'not_run',
                      'boundary': 'CoreCLR shim serializer, UI stub; actual source methods; no Windows Forms'}))


if __name__ == '__main__':
    main()
