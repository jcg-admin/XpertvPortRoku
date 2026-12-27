"""Sólo se ejecuta el callback de UI con el resultado sintético ya disponible."""
from desktop_source_layout import desktop_source_path
from installer import ROOT
from project_management_source_paths import HISTORICAL_APP
from partial_read import BASE
from pathlib import Path
import shutil
import subprocess
import tempfile

FIXTURE = r"""
using System;
class Field { public string Text="A"; public int ForeColor; }
class Fixture {
    Field txtIp=new(), txtUser=new(), txtPass=new(), lblDeviceStatus=new();
    int ErrorRed=1, WarnGold=2;
    bool busy=true, saved, shown;
    class Model { public bool DevEnabled=true; public string FriendlyName="",ModelName="",OsVersion=""; }
    Model dev=new();
    bool authOk=true;
    string authMsg="fixture", ip="A", user="A", pass="A";
    void SaveConfig(){saved=true;}
    void ShowDeviceInfo(Model data){shown=true;}
    void Log(string message){}
    void SetBusy(bool value,int n){busy=value;}
    void BeginInvoke(Action callback){callback();}
    void Deliver(){
"""
END = """
    }
    static int Main(){
        int failures=0;
        foreach(string scenario in new[]{"ok","ip","user","field","absent","denied"}){
            var ui=new Fixture();
            switch(scenario){
                case "ip": ui.txtIp.Text="B"; break;
                case "user": ui.txtUser.Text="B"; break;
                case "field": ui.txtPass.Text="B"; break;
                case "absent": ui.dev=null; break;
                case "denied": ui.authOk=false; break;
            }
            ui.Deliver();
            bool ok=!ui.busy && ui.saved==(scenario=="ok") && ui.shown==(scenario=="ok" || scenario=="denied");
            Console.WriteLine($"{scenario} guardado={ui.saved} presentado={ui.shown} válido={ok}");
            if(!ok) failures++;
        }
        return failures;
    }
}
"""


def check(source):
    start = source.index("this.BeginInvoke(", source.index("private void BtnTest_Click("))
    stop = source.index("\n            });", start)
    code = FIXTURE + source[start:stop] + END
    sdk = Path(shutil.which("dotnet")).resolve().parent
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp)
        (p/"Test.cs").write_text(code)
        (p/"Test.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        subprocess.run([sdk/"dotnet", sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll", "-nologo", "-nowarn:0414",
                        *("-r:"+str(lib) for lib in (sdk/"packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll")),
                        "-out:Test.dll", "Test.cs"], cwd=p, check=True, timeout=30)
        return subprocess.run([sdk/"dotnet", "Test.dll"], cwd=p, timeout=10).returncode


if __name__ == "__main__":
    print(BASE, flush=True)
    before = check(subprocess.check_output(["git", "show", f"{BASE}:{HISTORICAL_APP}/installer/XuperTvInstaller.cs"], cwd=ROOT, text=True))
    print("Actual", flush=True)
    after = check(desktop_source_path(ROOT, "installer").read_text())
    if (before, after) != (3, 0):
        raise AssertionError((before, after))
