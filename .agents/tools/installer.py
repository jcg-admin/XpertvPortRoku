"""D-01, D-02 y R-02. Métodos C# originales con transporte y formulario simulados."""
import argparse
import os
import shutil
from pathlib import Path
import subprocess
import tempfile
import zipfile

from desktop_source_layout import desktop_source_path
from project_management_source_paths import HISTORICAL_APP

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path("xupertv-roku/installer/XuperTvInstaller.cs")
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"

HARNESS = r"""
using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Collections.Generic;
using System.Net;

class HttpWebResponse : IDisposable {
    public HttpStatusCode StatusCode;
    public string StatusDescription = "simulado";
    public Dictionary<string,string> Headers = new() { ["WWW-Authenticate"] = "fixture" };
    public byte[] Body;
    public static int Active;
    public HttpWebResponse(int code, byte[] body) {
        StatusCode = (HttpStatusCode)code; Body = body; Active++;
    }
    public Stream GetResponseStream() => new MemoryStream(Body);
    public void Dispose() { Active--; }
}
class WebException : Exception {
    public HttpWebResponse Response;
    public WebException(HttpWebResponse response) : base("sin respuesta") { Response = response; }
}
class WebRequest {
    public static HttpWebRequest Create(string ignored) => new();
}
class HttpWebRequest {
    public string Method, UserAgent;
    public int Timeout;
    public Dictionary<string,string> Headers = new();
    public static int Requests;
    public static Queue<HttpWebResponse> Replies = new();
    public HttpWebResponse GetResponse() {
        Requests++;
        var reply = Replies.Dequeue();
        if (reply == null || (int)reply.StatusCode >= 400) throw new WebException(reply);
        return reply;
    }
}
class ThreadPool {
    public static void QueueUserWorkItem(Action<object> callback) => callback(null);
}
class Fixture {
    const int SuccessGreen = 1;
    const string GitHubManifestUrl = "fixture";
    string[] GitHubZipUrls = {"one", "two"};
    string customZipPath = "original", Text = "", output = "";
    int ForeColor;
    Fixture lblZipInfo => this;
    void BeginInvoke(Action action) => action();
    void Log(string text) { output += text; }
    string BuildDigestHeader(params string[] args) => "";
    static void Reply(int status, string text = "") =>
        HttpWebRequest.Replies.Enqueue(status == 0 ? null :
            new HttpWebResponse(status, Encoding.UTF8.GetBytes(text)));
    static int errors;
    static void Test(string name, bool result) {
        int open = HttpWebResponse.Active;
        bool pass = result && open == 0 && HttpWebRequest.Replies.Count == 0;
        Console.WriteLine($"{name} resultado={result} abiertas={open} pendientes={HttpWebRequest.Replies.Count} ok={pass}");
        if (!pass) errors++;
        HttpWebRequest.Requests = 0;
        HttpWebResponse.Active = 0;
        HttpWebRequest.Replies.Clear();
    }
    static int Main(string[] args) {
        if (args.Length > 0) {
            int expectedBuild = int.Parse(args[0]);
            Test("build-" + expectedBuild, EmbeddedBuildVersion == expectedBuild);
            if (expectedBuild == 0) {
                var invalid = new Fixture();
                invalid.CheckGitHubUpdate(true);
                Test("sin versión", invalid.output.Contains("versión del paquete integrado") &&
                    invalid.customZipPath == "original" && HttpWebRequest.Requests == 0);
            } else {
                foreach (int delta in new[] {-1, 0, 1}) {
                    var sample = new Fixture();
                    Reply(200, "build_version=" + (expectedBuild + delta));
                    if (delta > 0) Reply(200, "PK" + new string('x', 100000));
                    sample.CheckGitHubUpdate(true);
                    Test("remoto-" + (expectedBuild + delta), delta > 0 ?
                        File.Exists(sample.customZipPath) && HttpWebRequest.Requests == 2 : HttpWebRequest.Requests == 1 && sample.output.Contains("al día") &&
                        sample.customZipPath == "original");
                }
            }
            return errors == 0 ? 0 : 1;
        }
        var form = new Fixture();
        Reply(401);
        Test("challenge", form.GetDigestChallenge("") == "fixture");
        Reply(503);
        Test("challenge-error", form.GetDigestChallenge("") == null);
        Reply(0);
        Test("offline", form.GetDigestChallenge("") == null);
        foreach (int code in new[] {200, 403, 0}) {
            Reply(401); Reply(code);
            bool ok = form.TestDigestAuth("", "", "", out string message);
            Test("status-" + code, ok == (code == 200) &&
                message == (code == 0 ? "sin respuesta" : code == 200 ? "OK" : "403 simulado"));
        }
        foreach (string kind in new[] {"actual", "inválido", "fallo", "corto", "manifiesto", "alterno"}) {
            form = new Fixture();
            Reply(kind == "manifiesto" ? 503 : 200, kind == "inválido" ? "" :
                kind == "actual" ? "build_version=47" : "build_version=49");
            if (kind == "fallo" || kind == "corto" || kind == "alterno") {
                Reply(kind == "corto" ? 200 : 503, "PK");
                if (kind == "alterno") Reply(200, "PK" + new string('x', 100000));
                else Reply(kind == "corto" ? 200 : 503, "PK");
            }
            form.CheckGitHubUpdate(true);
            string expected = kind switch {
                "actual" => "al día", "inválido" => "leer build_version",
                "manifiesto" => "Error consultando", "alterno" => "descargada",
                _ => "No se pudo descargar"
            };
            Test(kind, form.output.Contains(expected) &&
                (kind == "alterno" ? File.Exists(form.customZipPath) && form.ForeColor == SuccessGreen : form.customZipPath == "original"));
        }
        return errors == 0 ? 0 : 1;
    }
"""

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--baseline", action="store_true")
    parser.add_argument("--versions", action="store_true")
    args = parser.parse_args()
    source = (subprocess.check_output(["git", "show", BASE + ":" + str(SOURCE).replace("xupertv-roku", HISTORICAL_APP, 1)], cwd=ROOT).decode()
              if args.baseline else desktop_source_path(ROOT, "installer").read_text())
    print(BASE if args.baseline else "árbol de trabajo", flush=True)
    methods = "\n".join(line for line in source.splitlines()
                       if " EmbeddedBuildVersion =" in line or " EmbeddedZipResourceName =" in line)
    if "ReadEmbeddedBuildVersion()" in source:
        start = source.index("        private static int ReadEmbeddedBuildVersion()")
        methods += source[start:source.index("\n        }", start) + 10] + "\n"
        if "v47" in source:
            raise ValueError("Versión fija en el formulario")
    for signature in ("void CheckGitHubUpdate", "string GetDigestChallenge", "bool TestDigestAuth"):
        start = source.index("        private " + signature + "(")
        if signature == "void CheckGitHubUpdate" and "private long packageEpoch" in source:
            start = source.index("        private long packageEpoch")
            end = source.index("\n        }", source.index("        private void CheckGitHubUpdate(")) + 10
            methods += source[start:end] + "\n"
            continue
        methods += source[start:source.index("\n        }", start) + 10] + "\n"
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        (folder / "Program.cs").write_text(HARNESS + methods + "}\n")
        runtime = Path(shutil.which("dotnet")).resolve()
        compiler = runtime.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
        refs = runtime.parent / "packs/Microsoft.NETCore.App.Ref"
        libraries = ["-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")]
        env = dict(os.environ, TMPDIR=directory, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        (folder / "Fixture.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App",'
            '"version":"8.0.0"}}}')
        errors = 0
        for build in ([47, 49, 0] if args.versions else [47]):
            with zipfile.ZipFile(folder / "fixture.zip", "w", zipfile.ZIP_DEFLATED) as package:
                value = str(build) if build else "49x"
                package.writestr("manifest", "title=Fixture\r\nbuild_version=" + value + "\r\n")
            subprocess.run([runtime, compiler, "-nologo", "-out:Fixture.dll", *libraries,
                            "-resource:fixture.zip,XuperTV-v3-fixed.zip", "Program.cs"],
                           cwd=folder, env=env, check=True)
            params = [str(build)] if args.versions else []
            errors |= subprocess.run([runtime, "Fixture.dll", *params], cwd=folder, env=env).returncode
        return errors


if __name__ == "__main__":
    raise SystemExit(main())
