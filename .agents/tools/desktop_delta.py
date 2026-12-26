"""Reconcile historical RIDs and exercise isolated source contracts offline."""
from collections import Counter
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import dnfile
from decompile import PRIVATE, require
from differential import APP
from managed import ROOT, FILES, Metadata, compare, digest

REVS = dict(A="8656d3bb872afe61fb414027eef11d229d849767",
            C="9f85e2c8405b5632a595e0c3146fb6f9da3b4cff",
            D="3c40d67900dc63969b6144611c33dfb6d30b9a0f")
RUN = ROOT / "research/runs"
OWNERS = {
    "Bridge": {"Main":[1], "InitializeUi":[3], "MakeBtn":[4], "BtnFirewall_Click":[27],
               "DetectLanIp":[28], "FindFfmpeg":[29], "palette":[41], "HandleClient":[51,52,53],
               "HandleSession":[60,61,62], "SetStreamLabel":[74], "Log":[76]},
    "Installer": {"InitializeUi":[20], "CreateCard":[21], "CreateStepBadge":[22],
                  "CreateTextBox":[23], "CreateButton":[24], "DiscoverRokus":[35,70,71,72,73],
                  "GetLocalSubnets":[36], "ShowDeviceInfo":[39], "FinishInstallError":[42,85,86],
                  "PostPluginInstall":[46], "BuildDigestHeader":[47], "ParseDigestParam":[48],
                  "Md5Hex":[49], "BtnScan_Click":[57,68,69], "CheckGitHubUpdate":[59,61,63,64,66],
                  "BtnTest_Click":[74,76], "BtnInstall_Click":[78,79,82,84], "BtnLaunch_Click":[87]}}
TESTED = {"Bridge": [4,29,51,52,53,60,61,62,74,76], "Installer":[21,22,23,24,39,42,86]}


def read(label, path):
    return subprocess.check_output(["git","show",REVS[label]+":"+path.replace("xupertv-roku", "XuperTV Roku vmanguangua fixed", 1)],cwd=ROOT)


def fragment(source, name):
    if name == "palette":
        return "\n".join(line for line in source.splitlines() if "static readonly Color" in line)
    match = re.search(r"^        (?:private|public) [^\n]*?\b"+name+r"(?:\(|$)",source,re.M)
    require(match is not None, name)
    return source[match.start():source.index("\n        }",match.start())+10]


def reconcile(key, sources, old):
    binaries = {}
    for label, rev in [("B","C"),("D","D")]:
        data = read(rev, FILES[key])
        binaries[label] = Metadata(dnfile.dnPE(data=data)).report(data)
    shared = compare(*binaries.values())["shared"]
    owners = {}
    rows = {}
    levels = Counter()
    for owner, ids in OWNERS[key].items():
        owners[owner] = {label:digest(fragment(source,owner).encode()) for label,source in sources.items()}
        for rid in ids:
            token = f"06{rid:06x}"
            record = old[token]
            name = record["signature"]
            require(record["level"] == 4 and record["cil"] == binaries["B"]["methods"][name]["body_sha256"]
                    and shared[name] == "same_bytes", token)
            contract = owner if rid in TESTED[key] else None
            rows[token] = dict(owner=owner, BD=shared[name], level=6 if contract else 5,
                               contract_C=contract, role=record["responsibility"])
    for token, previous in old.items():
        require((previous["level"] == 4) == (token in rows), token)
        levels[rows.get(token,previous)["level"]] += 1
    audio = {}
    if key == "Bridge":
        for rid in range(11,17):
            token = f"06{rid:06x}"
            record = old[token]
            name = record["signature"]
            require(shared[name] == "same_bytes", token)
            audio[token] = dict(BD=shared[name], method=name.split("::")[1].split("(")[0])
    return dict(historical_levels=levels, delta=rows, source_sha256=owners, audio_BD=audio,
                pe={label:b["sha256"] for label,b in binaries.items()})


STUB = r"""
using System;
using System.Text;
using System.Text.RegularExpressions;
using System.Drawing;
using System.IO;
using System.Collections.Generic;
class Panel { public Point Location; public Size Size; public Color BackColor,ForeColor; public string Text;
 public object Font,TextAlign,BorderStyle,FlatStyle,Cursor; public int BorderSize=2; }
class Button:Panel { public Panel FlatAppearance=new Panel(); }
class TextBox:Panel {}
class Label:Panel {}
class Font { public Font(string name,float size,int style){} }
enum ContentAlignment { MiddleCenter }
enum BorderStyle { FixedSingle }
enum FlatStyle { Flat }
class Cursors { public const int Hand=1; }
class FontStyle { public const int Bold=1; }
class RokuDevice { public string FriendlyName="X",ModelName="M",OsVersion="1"; public bool DevEnabled,SupportsHevcHint; }
enum MessageBoxButtons { OK }
enum MessageBoxIcon { Error }
class MessageBox { public static string result; public static void Show(string m,string t,MessageBoxButtons a, MessageBoxIcon b){ result=m; } }
class File { public static HashSet<string> present=new(); public static bool Exists(string x)=>present.Contains(x); }
class Directory { public static bool Exists(string x)=>false; public static string[] GetFiles(string x,string y,SearchOption z)=>throw new Exception(); }
class Environment { public enum SpecialFolder { LocalApplicationData }
 public static string GetFolderPath(SpecialFolder x)=>""; public static string GetEnvironmentVariable(string x)=>" ;first; second "; }
class Probe {
    Label lblStream=new(),lblDeviceStatus=new();
    string last;
    bool InvokeRequired=true,busy=true;
    Action pending;
    void BeginInvoke(Action a){pending=a;}
    void SetBusy(bool b,int value){busy=b||value!=0;}
    void AppendLog(string s){last=s;}
    static void Check(bool ok){if(!ok)throw new Exception("contract");}
    static void Main(){new Probe().Run();}
    void Run(){
        var card=CreateCard(5,6,7,8);Check(card.Size==new Size(7,8)&&card.Location==new Point(5,6)&&card.BackColor==CardBg);
        var badge=CreateStepBadge("step",7,8);Check(badge.Text=="step"&&badge.Location==new Point(7,8)&&badge.Size==new Size(68,22));
        var tb=CreateTextBox(2,4,80);Check(tb.Location==new Point(2,4)&&tb.Size==new Size(80,25)&&tb.BackColor==InputBg);
        foreach(var b in new[]{MakeBtn("x",1,2,3,4,Color.Red),CreateButton("x",1,2,3,4,Color.Red)})
            Check(b.Text=="x"&&b.BackColor==Color.Red&&b.Location==new Point(1,2)&&b.Size==new Size(3,4)&&b.FlatAppearance.BorderSize==0);
        ShowDeviceInfo(null);Check(lblDeviceStatus.Text==null);
        var dev=new RokuDevice();ShowDeviceInfo(dev);Check(lblDeviceStatus.ForeColor==ErrorRed);
        dev.DevEnabled=true;ShowDeviceInfo(dev);Check(lblDeviceStatus.ForeColor==SuccessGreen&&lblDeviceStatus.Text.Contains("HD"));
        dev.SupportsHevcHint=true;ShowDeviceInfo(dev);Check(lblDeviceStatus.Text.Contains("HEVC"));
        SetStreamLabel("delay");Check(lblStream.Text==null);pending();Check(lblStream.Text=="delay");
        Log("delay");Check(last==null);pending();Check(last.EndsWith(" delay"));
        InvokeRequired=false;SetStreamLabel("now");Check(lblStream.Text=="now");
        Log("now");Check(last.EndsWith(" now"));
        FinishInstallError("failure");Check(busy&&MessageBox.result==null);pending();
        Check(!busy&&MessageBox.result=="failure"&&lblDeviceStatus.ForeColor==ErrorRed&&lblDeviceStatus.Text.EndsWith("failure")&&last.EndsWith("failure"));
        Check(FindFfmpeg()==null);
        foreach(var dir in new[]{"second","first",AppDomain.CurrentDomain.BaseDirectory}){
            var item=Path.Combine(dir,"ffmpeg.exe");File.present.Add(item);Check(FindFfmpeg()==item);
        }
        object Ping(int DefaultPort){string localIp="test",encoderName="a";return PING_EXPR;}
        object Session(string sid,int count){string playUrl="test",enc="b";var tracks=new { Count=count };return SESSION_EXPR;}
        void Values(object x,object y,object z){Check(x.Equals(y)&&y.Equals(x)&&!x.Equals(z)&&!x.Equals(null)&&x.GetHashCode()==y.GetHashCode());}
        Values(Ping(1),Ping(1),Ping(2));Check(Ping(1).ToString().Contains("port = 1"));
        Values(Session("a",1),Session("a",1),Session("b",1));
        Check(Session("a",1).ToString().Contains("sid = a"));
        Check(Session("a",1).ToString().Contains("audioCount") == HAS_COUNT);
        Check(Session("a",1).Equals(Session("a",2)) != HAS_COUNT);
        int ix=0;
        foreach(var tag in new[]{null,"","spa","eng","FRE","es-MX","pt_BR","de","jp","en","latino","ES","fra","qaa","12","español","eng","deu"}){
            string title=++ix==17?"American English":tag=="deu"?"Africa":"";
            CLASSIFY
            Console.WriteLine(string.Join("|",tag??"null",title,SanitizeIsoLang(tag),iso,priority,name));
        }
    }
"""


def exercise(src, label):
    bridge = src["Bridge"][label]
    installer = src["Installer"][label]
    template = STUB
    for marker, owner, prefix in [("PING_EXPR","HandleClient","JavaScriptSerializer()"),
                                   ("SESSION_EXPR","HandleSession","ser")]:
        body = fragment(bridge,owner)
        start = body.index(prefix+".Serialize(new")+len(prefix+".Serialize(")
        template = template.replace(marker,body[start:body.index(");",start)])
    bodies = [fragment(bridge,n) for n in "palette MakeBtn SetStreamLabel Log FindFfmpeg SanitizeIsoLang ClassifyAudioTrack".split()]
    bodies.extend(fragment(installer,n) for n in "CreateCard CreateStepBadge CreateTextBox CreateButton ShowDeviceInfo FinishInstallError".split())
    if label == "C":
        bodies.append(fragment(bridge,"AudioTrack"))
        classify = """var a=new AudioTrack{Tag=tag,Title=title};ClassifyAudioTrack(a,"");
                      string iso=a.Language,name="";int priority=a.Priority;"""
    else:
        classify = 'ClassifyAudioTrack(tag,title,1,out var iso,out var name,out var priority);'
    template = template.replace("CLASSIFY",classify).replace("HAS_COUNT",str(label=="D").lower())
    sdk = Path(shutil.which("dotnet")).resolve().parent
    with tempfile.TemporaryDirectory(dir=PRIVATE) as folder:
        path = Path(folder)
        (path/"Test.cs").write_text(template+"\n".join(bodies)+"\n}")
        (path/"Test.runtimeconfig.json").write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        subprocess.run([sdk/"dotnet",sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll","-nologo","-warn:0",
                        *("-r:"+str(lib) for lib in (sdk/"packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0/*.dll")),
                        "-out:Test.dll","Test.cs"],cwd=path,check=True,timeout=30)
        return [line.split("|") for line in subprocess.check_output(
            [sdk/"dotnet","Test.dll"],cwd=path,text=True,timeout=10).splitlines()]


def main():
    PRIVATE.mkdir(exist_ok=True)
    require(not PRIVATE.is_symlink(),"Custodia")
    old = json.loads((RUN/"exec04/semantics.json").read_text())
    src = {k:{label:read(label,APP+k+".cs").decode() for label in REVS} for k in OWNERS}
    data = {k:reconcile(k,src[k],old[k]["methods"]) for k in OWNERS}
    c,d = (exercise(src,label) for label in ("C","D"))
    history = (RUN/"exec04/differential.log").read_text().splitlines()[1:17]
    require(len(c)==len(d)==18 and len(history)==16,"counts")
    for i,line in enumerate(history):
        _,b0,c0 = line.split(" | ")
        require(b0 == "lang "+" ".join([d[i][0],d[i][2]]) and
                c0 == "lang "+" ".join([c[i][0],c[i][2]]),line)
    require([i+1 for i in range(16) if c[i][2]!=d[i][2]]==[5,6,7,9,11,16],"tags")
    require([r[3] for r in c[-2:]]==["eng","deu"] and [r[3] for r in d[-2:]]==["spa","fra"],"titles")
    require([r[3] for r in d[:16]] == ["und","und","spa","eng","fra","spa","ptb","deu",
                                       "jp","eng","spa","spa","fra","qaa","und","spa"], "classification D")
    require(all(r[2]==r[3] for r in c) and c[5][4]=="0" and d[5][4]=="1","classification C")
    data.update(revisions=REVS, audio=dict(columns=["tag","title","normalized","classified","priority","name"],C=c,D=d))
    print(json.dumps(data,ensure_ascii=False,sort_keys=True,indent=2))


if __name__ == "__main__":
    main()
