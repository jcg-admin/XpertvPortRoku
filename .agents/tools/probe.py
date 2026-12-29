"""R-01. Prueba las cancelaciones del sondeo de códecs sin red ni disco Roku."""
import json
import re
import subprocess
import tempfile
from pathlib import Path

from roku.source_locator import current

from project_management_source_paths import HISTORICAL_APP

ROOT = Path(__file__).resolve().parents[2]
APP = Path("xupertv-roku")
TASK = APP / "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
# Nombre, función, evento, datos y resultado. 0 representa vencimiento.
CASES = [
    ("timeout", "hls", 0, "", ""),
    ("inicio rechazado", "hls", -2, "", ""),
    ("evento ajeno", "hls", -1, "", ""),
    ("error HTTP", "hls", 503, "avc1", ""),
    ("sin pista", "hls", 200, "#EXTM3U", ""),
    ("avc1", "hls", 200, "AVC1", "H.264/AVC"),
    ("avc3", "hls", 200, "avc3", "H.264/AVC"),
    ("hvc1", "hls", 200, "HVC1", "H.265/HEVC"),
    ("hev1", "hls", 200, "hev1", "H.265/HEVC"),
    ("timeout rango", "range", 0, "", False),
    ("rango parcial", "range", 206, "", True),
    ("timeout archivo", "file", 0, "", True),
    ("timeout portal", "portal", 0, "", True),
]

HARNESS = """
function NewHttpReq(url, headers)
    return m.fake
end function
function FakeWait(ms, port)
    m.fake.waits.Push(ms)
    if m.code = 0 then return invalid
    kind = "roUrlEvent"
    if m.code = -1 then kind = "otro"
    return {kind:kind, code:m.code, body:m.body}
end function
sub FakeDelete(path)
    m.fake.deletes++
end sub
function Api_BuildPortalUrls(op, k)
    return ["a","b","c","d","e"]
end function
function Api_PortalHeaders(k)
    return {}
end function
function v4a32(op, args)
    return "{}"
end function
sub RunCase(mode, code, body)
    m.code = code
    m.body = body
    m.fake = {
        waits: [], cancels: 0, deletes: 0, started: code <> -2
        SetMessagePort: sub(port)
        end sub
        EnableEncodings: sub(flag)
        end sub
        AddHeader: sub(key, value)
        end sub
        AsyncGetToString: function()
            return m.started
        end function
        AsyncGetToFile: function(path)
            return m.started
        end function
        AsyncPostFromString: function(payload)
            return m.started
        end function
        AsyncCancel: sub()
            m.cancels++
        end sub
    }
    if mode = "hls"
        result = ProbeHlsManifest("local", {})
    else if mode = "range"
        result = ProbeSupportsRange("local", {})
    else if mode = "file"
        result = (FetchByteRange("local", {}, 0, 1) = invalid)
    else
        result = (ProbeOp({}, "local", {}) = invalid)
    end if
    print FormatJson([result, m.fake.waits, m.fake.cancels, m.fake.deletes])
end sub
sub Main()
"""


def simulate(revision):
    def read(path):
        if revision:
            return subprocess.check_output(["git", "show", revision + ":" + path.as_posix().replace("xupertv-roku", HISTORICAL_APP, 1)], cwd=ROOT, text=True)
        return current(ROOT / APP, path.relative_to(APP).as_posix()).read_text(encoding="utf-8")

    code = []
    for path, names in [(TASK, ["ProbeHlsManifest", "ProbeSupportsRange", "FetchByteRange", "ProbeOp"]),
                        (APP / "source/d29a3.brs", ["SafeStr"])]:
        source = read(path)
        for name in names:
            function, = re.findall(rf"^function {name}\(.*?^end function\b", source, re.M | re.S)
            code.append(function)
    script = "\n".join(code).replace('CreateObject("roMessagePort")', '0')
    script = script.replace("wait(", "FakeWait(").replace("DeleteFile(", "FakeDelete(")
    script = script.replace("type(msg)", "msg.kind").replace("msg.GetResponseCode()", "msg.code")
    script = script.replace("msg.GetString()", "msg.body") + "\n" + HARNESS
    for _, mode, status, body, _ in CASES:
        script += f'    RunCase("{mode}", {status}, "{body}")\n'
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "test.brs").write_text(script + "end sub\n", encoding="utf-8")
        output = subprocess.check_output([BRS, "test.brs"], cwd=tmp, text=True, timeout=20)
    failures = []
    for case, row in zip(CASES, output.splitlines(), strict=True):
        name, mode, status, _, result = case
        waits = {"hls": [4000], "range": [4000], "file": [5000], "portal": [6500] * 4}[mode]
        if status == -2:
            waits = []
        expected = [result, waits, len(waits) if status == 0 else 0, int(mode == "file")]
        actual = json.loads(row)
        if actual != expected:
            failures.append((name, actual))
        print(name, "OK" if actual == expected else "FALLÓ", actual)
    return failures


if __name__ == "__main__":
    print("brs", subprocess.check_output([BRS, "--version"], text=True).strip())
    for revision, expected in [(BASE, [("timeout", ["", [4000], 0, 0])]), (None, [])]:
        print(revision or "Actual")
        failures = simulate(revision)
        if failures != expected:
            raise AssertionError(failures)
        print(len(CASES) - len(failures), "de", len(CASES), "correctos")
