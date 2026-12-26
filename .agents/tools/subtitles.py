"""WS07. Ejecuta el código de selección SRT con eventos y transporte simulados."""
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
from project_management_source_paths import revision_app

APP = "xupertv-roku/components/"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"


def source(path, ref):
    if ref:
        return subprocess.check_output(["git", "show", ref + ":" + revision_app(ROOT, ref) + "/components/" + path], cwd=ROOT, text=True)
    return (ROOT / APP / path).read_text()


def extract(text, name):
    return re.search(rf"(?ims)^(sub|function) {name}\(.*?^end \1\b", text)[0]


MOCK = """
sub FlashAV(label)
end sub
sub ClosePlayerMenu()
end sub
function FakeTask()
    return {
        observed: false
        ObserveField: sub(field, handler)
            m.observed = true
        end sub
        UnobserveField: sub(field)
            m.observed = false
        end sub
        isSameNode: function(other)
            return m.serial = other.serial
        end function
    }
end function
function MakeEvent(task, data)
    return {
        task: task
        data: data
        GetData: function()
            return m.data
        end function
        GetRoSGNode: function()
            return m.task
        end function
    }
end function
function Cue(label)
    return [{s: 0, e: 2, t: label}]
end function
sub ResetPlayer()
    m.video = {position: 1}
    m.subOffset = 0
    m.subCache = {}
    m.subLangIdx = 0
    m.subLabel = {}
    m.subShadow = {}
    m.subGroup = {}
    m.srtTask = invalid
    m.bridgeUsed = false
    m.vodGen = 0
    m.liveGen = 0
    m.vodPlaybackState = "PLAYBACK_FAILED"
    SubOff()
end sub
sub CheckResult(label, ok)
    if ok then print "OK " + label else print "FAIL " + label
end sub
sub Main()
    ResetPlayer()
    LoadSub("a")
    first = m.srtTask
    first.serial = 1
    LoadSub("b")
    second = m.srtTask
    second.serial = 2
    CheckResult("release", first.control = "STOP" and not first.observed)
    OnSrtParsed(MakeEvent(first, Cue("A")))
    CheckResult("stale-first", m.subLabel.text = "" and m.subCache.b = invalid)
    OnSrtParsed(MakeEvent(second, Cue("B")))
    CheckResult("current", m.subLabel.text = "B")
    OnSrtParsed(MakeEvent(first, Cue("A")))
    CheckResult("stale-last", m.subLabel.text = "B" and m.subCache.b[0].t = "B")
    LoadSub("c")
    third = m.srtTask
    third.serial = 3
    RenderSubAt(1)
    CheckResult("hide-old", not m.subGroup.visible and m.subLabel.text = "")
    LoadSub("b")
    OnSrtParsed(MakeEvent(third, Cue("C")))
    CheckResult("cached", m.subLabel.text = "B")
    ResetPlayer()
    LoadSub("a")
    first = m.srtTask
    first.serial = 4
    LoadSub("a")
    m.srtTask.serial = 5
    OnSrtParsed(MakeEvent(first, Cue("A")))
    CheckResult("same-url", not m.subGroup.visible)
    latest = m.srtTask
    SubOff()
    OnSrtParsed(MakeEvent(latest, Cue("A")))
    CheckResult("off", not m.subGroup.visible and m.subCues.Count() = 0)
    ResetPlayer()
    LoadSub("a")
    first = m.srtTask
    first.serial = 6
    OnSrtParsed(MakeEvent(first, []))
    CheckResult("retry", m.subCache.a = invalid and not m.subGroup.visible)
    LoadSub("b")
    second = m.srtTask
    second.serial = 7
    m.subCache.c = Cue("C")
    OnControlChanged(MakeEvent(invalid, "stop"))
    OnSrtParsed(MakeEvent(second, Cue("B")))
    CheckResult("stop", not m.subGroup.visible and m.subCache.Count() = 0 and m.srtTask = invalid)
end sub
"""


def player(ref):
    text = source("5ac93.brs", ref)
    names = ["SubOff", "LoadSub", "OnSrtParsed", "CurPos", "RenderSubAt", "OnControlChanged"]
    for task in ("StopTsProxy", "StopVodDurTask"):
        if f"sub {task}(" in text:
            names.append(task)
    if "sub ResetSubContent(" in text:
        names.append("ResetSubContent")
        for name in ["OnVodContentSet", "OnChannelCodeSet", "OnControlChanged"]:
            if "ResetSubContent()" not in extract(text, name):
                raise AssertionError(name)
    code = "\n".join(extract(text, name) for name in names)
    return code.replace('CreateObject("roSGNode", "SrtTask")', "FakeTask()") + MOCK


def run(program):
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "test.brs").write_text(program)
        out = subprocess.check_output([BRS, "test.brs"], cwd=tmp, text=True, timeout=10)
    print(out, end="")
    return out.splitlines()


TRANSPORT = """
function MockTransfer()
    return {
        SetCertificatesFile: sub(path)
        end sub
        InitClientCertificates: sub()
        end sub
        SetUrl: sub(value)
            m.url = value
        end sub
        GetToFile: function(path)
            if m.url = "read" or m.url = "missing" then return 200
            return 404
        end function
        GetToString: function()
            if m.url = "empty" then return ""
            if m.url = "invalid" then return invalid
            return "backup"
        end function
    }
end function
function MockBytes()
    return {
        valid: m.top.url = "read"
        ReadFile: function(path)
            return m.valid
        end function
    }
end function
function BytesToUtf8(data)
    return "primary"
end function
function ParseSrt(value)
    return [value]
end function
sub RecordDelete(path)
    m.deleted = m.deleted + 1
end sub
sub Main()
    for each link in ["", "read", "missing", "fallback", "empty", "invalid"]
        m.top = {url:link}
        m.deleted = 0
        RunSrt()
        value = "-"
        if m.top.cues.Count() > 0 then value = m.top.cues[0]
        print link + ":" + value + ":" + m.deleted.ToStr()
    end for
end sub
"""


def transport(ref):
    code = extract(source("Tasks/8f036.brs" if ref else "Tasks/subtitle_task.brs", ref), "RunSrt")
    return (code.replace('CreateObject("roUrlTransfer")', 'MockTransfer()')
                .replace('CreateObject("roByteArray")', 'MockBytes()')
                .replace("DeleteFile(tmp)", "RecordDelete(tmp)")
                .replace("Rnd(2147483647)", "1") + TRANSPORT)


if __name__ == "__main__":
    for ref in (BASE, None):
        print(ref or "Actual")
        lines = run(player(ref))
        failures = {x for x in lines if x.startswith("FAIL ")}
        if len(lines) != 10 or (ref and len(failures) != 9) or (not ref and failures):
            raise AssertionError(lines)
        expected = [":-:0"] + [f"{link}:{result}:{0 if ref else 1}" for link, result in
                               [("read", "primary"), ("missing", "backup"),
                                ("fallback", "backup"), ("empty", "-"), ("invalid", "-")]]
        if run(transport(ref)) != expected:
            raise AssertionError(expected)
