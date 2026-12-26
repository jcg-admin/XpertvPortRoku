from project_management_source_paths import HISTORICAL_APP

"""Contraste A/B/C de tres cuerpos puros revisados. Sólo compila en custodia."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

from decompile import PRIVATE, ROOT, sha, require
from rebuild import recover

BASE = "69e04d3ae9c519274817bb598262a2339b47e17e"
CURRENT = "8d59c27ed385af220010ad872e6efe502d9154a1"
APP = "xupertv-roku/installer/XuperTv"
AUDITED = [
    ("Bridge", "SanitizeIsoLang", "0600000c", "58838a1060841bad636f3af07a3f73c1fedb559f1fb0aef8414c76437fc23790"),
    ("Installer", "GetXmlTag", "06000026", "23d0f837a44d6c972357aef77398e7d015492822e7a3ef78db133da9e7cae19a"),
    ("Installer", "ExtractRokuInstallResult", "06000032", "77812be926326d1e67c328640e3dbf431e77be819ba817a6c2e1024a6af64716")]
HARNESS = r"""
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Xml;
class Control {
    public static void Main() {
        var x = new Control();
        foreach(var tag in new[]{null,"","spa","eng","FRE","es-MX","pt_BR","de","jp","en","latino","ES","fra","qaa","12","español"})
            Console.WriteLine("lang " + (tag ?? "null") + " " + SanitizeIsoLang(tag));
        foreach(var xml in new[]{"<r/>","<r><t/></r>","<r><t>A</t><t>B</t></r>","<r><t> A </t></r>"}){
            var doc = new XmlDocument(); doc.LoadXml(xml);
            Console.WriteLine("xml ["+x.GetXmlTag(doc,"t")+"]");
        }
        foreach(var html in new[]{"", "plain","<font>A</font><font>A</font>","<FONT><b>A</b></FONT><font>B</font>",new string('x',251)}){
            var result = x.ExtractRokuInstallResult(html);
            Console.WriteLine("summary " + result.Length + " " + (result.Length>20 ? "long" : result));
        }
    }
"""
def member(key, name, token, expected, revision):
    if revision is None:
        folder, _ = recover(key)
        path = folder / "methods" / (token + ".cs")
        require(sha(path) == expected, "Cuerpo no revisado")
        raw = path.read_text()
        return raw[raw.index("private "):]
    source = subprocess.check_output(["git","show",revision+":"+APP.replace("xupertv-roku", HISTORICAL_APP, 1)+key+".cs"],cwd=ROOT,text=True)
    line = next(line for line in source.splitlines() if "private " in line and " "+name+"(" in line)
    start = source.index(line)
    return source[start:source.index("\n        }",start)+10]


def run(folder, label, revision):
    pieces = []
    for entry in AUDITED:
        if revision == BASE and entry[0] == "Bridge":
            pieces.append('static string SanitizeIsoLang(string tag) => "absent";')
        else:
            pieces.append(member(*entry,revision))
    path = folder / label
    path.mkdir()
    (path/"Test.cs").write_text(HARNESS+"\n".join(pieces)+"\n}")
    (path/"Test.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
    sdk = Path(shutil.which("dotnet")).resolve().parent
    with (path/"diagnostics.log").open("w") as log:
        subprocess.run([sdk/"dotnet",sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll","-nologo",
                        *("-r:"+str(lib) for lib in (sdk/"packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll")),
                        "-out:Test.dll","Test.cs"],cwd=path,stdout=log,stderr=log,check=True,timeout=30)
    return subprocess.check_output([sdk/"dotnet","Test.dll"],cwd=path,text=True,timeout=10).splitlines()


if __name__ == "__main__":
    os.umask(0o077)
    folder = Path(tempfile.mkdtemp(prefix="pure-",dir=PRIVATE))
    original = subprocess.check_output(["git","show",BASE+":"+APP.replace("xupertv-roku", HISTORICAL_APP, 1)+"Bridge.cs"],cwd=ROOT,text=True)
    require("SanitizeIsoLang" not in original,"Revisar presencia en A")
    a,b,c = [run(folder,k,r) for k,r in zip("ABC",[BASE,None,CURRENT])]
    require(len(a)==len(b)==len(c)==25,"Controles incompletos")
    print("A B C · absent indica método ausente, sin ejecución de ese método")
    for i,(left,mid,right) in enumerate(zip(a,b,c)):
        print(i+1,left.rstrip(),"|",mid.rstrip(),"|",right.rstrip())
    require(a[16:] == b[16:] == c[16:], "Divergencia del instalador")
    require([i+1 for i in range(16) if b[i] != c[i]] == [5,6,7,9,11,16], "Contraste lingüístico")
    require([x.split()[-1] for x in c[:16]] ==
            "und und spa eng fra spa por deu jpn eng spa spa fra qaa und spa".split(), "Normalización")
    require(c[16:] == ["xml []","xml []","xml [A]","xml [A]","summary 0 ","summary 5 plain","summary 1 A","summary 3 A B","summary 250 long"],"Resultados de UI")
