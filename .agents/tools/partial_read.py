"""Caracteriza EOF con lectura de un byte y cabeceras sintéticas."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

from loopback import SOURCE

BASE = "5650277f8bdb12a88536b7eaa0b4b86912c12211"
PREFIX = r"""
using System;
using System.Text;
using System.Collections.Generic;
class NetworkStream : System.IO.MemoryStream {
    public NetworkStream(string input):base(Encoding.ASCII.GetBytes(input)) {}
    public override int Read(byte[] b,int i,int n) => base.Read(b,i,Math.Min(n,1));
}
class Input {
    static int failures;
    static void Check(string name,string header,string data,bool expected) {
        using var stream = new NetworkStream("POST /fixture HTTP/1.1\r\n" + header + "\r\n\r\n" + data);
        bool ok = ReadHttpRequest(stream,out var method,out var path,out var headers,out var body);
        bool pass = ok == expected && (!ok || Encoding.ASCII.GetString(body ?? Array.Empty<byte>())==data);
        Console.WriteLine($"{name} esperado={expected} recibido={ok} válido={pass}");
        if (!pass) failures++;
    }
    static int Main() {
        Check("fragmentada","Content-Length: 5","hello",true);
        Check("sin cuerpo","Content-Length: 0","",true);
        Check("corte parcial","Content-Length: 5","he",false);
        Check("corte inicial","Content-Length: 5","",false);
        Check("longitud inválida","Content-Length: abc","",false);
        Check("longitud negativa","Content-Length: -1","",false);
        Check("fuera del límite","Content-Length: 2097152","",false);
        Check("cabecera sin terminar","X-Fixture: "+new string('a',32768),"",false);
        return failures;
    }
"""


def test(code):
    start = code.index("private static bool ReadHttpRequest(")
    end = code.find("private static void SendJson(", start)
    if end < 0:
        end = code.rindex("\n    }")
    method = code[start:end]
    sdk = Path(shutil.which("dotnet")).resolve().parent
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp)
        (p/"Input.cs").write_text(PREFIX + method + "}")
        (p/"Input.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        subprocess.run([sdk/"dotnet", sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo",
                        *("-r:"+str(lib) for lib in (sdk/"packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll")),
                        "-out:Input.dll", "Input.cs"], cwd=p, check=True, timeout=30)
        result = subprocess.run([sdk/"dotnet", "Input.dll"], cwd=p, env=dict(os.environ, TMPDIR=tmp),
                                text=True, stdout=subprocess.PIPE, timeout=15)
        print(result.stdout, end="")
        if len(result.stdout.splitlines()) != 8:
            raise ValueError("Resultado incompleto")
        return result.returncode


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[2]
    print(BASE)
    old = test(subprocess.check_output(["git", "show", BASE+":"+str(SOURCE.relative_to(root))], cwd=root, text=True))
    print("Actual")
    parser = SOURCE.with_name("BridgeHttpRequest.cs")
    new = test((parser if parser.is_file() else SOURCE).read_text())
    if (old,new) != (6,0):
        raise AssertionError((old,new))
