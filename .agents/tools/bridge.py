"""Ejecuta RunBridgeTask con transporte y reloj simulados en brs."""
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

from roku.source_locator import BRIDGE_TASK, current_product, revision_bytes

ROOT = Path(__file__).resolve().parents[2]
APP = Path("xupertv-roku")
TASK = APP / BRIDGE_TASK
BASELINE = "69f16dbf8b92c69e951904a8552827864980c98d"
BRS = shutil.which("brs") or ROOT.parent / ".xpr/node_modules/.bin/brs"
CASES = [
    ("stop", False, 200, {"ok": True}, "async_request_failed"),
    ("stop", True, 0, {}, "timeout"),
    ("stop", True, -1, {}, "unexpected_event"),
    ("stop", True, 500, {"ok": True}, "http_500"),
    ("stop", True, 200, {"ok": False}, "invalid_response"),
    ("stop", True, 200, [], "invalid_response"),
    ("stop", True, 200, {"ok": True}, "ok"),
    ("ping", True, 200, {"ok": True}, "ok"),
    ("ping", True, 0, {}, "timeout"),
    ("ping", True, 503, {}, "offline"),
    ("session", True, 200, {"ok": True, "playUrl": "fixture"}, "ok"),
    ("session", True, 200, {"ok": True}, "transcode_failed"),
    ("session", True, 0, {}, "timeout"),
    ("session", False, 0, {}, "async_request_failed"),
    ("other", True, 0, {}, "unknown_action"),
]


BASELINE_ERRORS = {
    "async_request_failed": "async_fallo",
    "unexpected_event": "evento_inesperado",
    "invalid_response": "respuesta_invalida",
    "transcode_failed": "transcode_fallo",
    "unknown_action": "accion_desconocida",
}


def simulate(source, historical=False):
    code = source[source.index("sub RunBridgeTask"):]
    code = code.replace('CreateObject("roUrlTransfer")', 'm.fake')
    code = code.replace('CreateObject("roMessagePort")', '0')
    code = code.replace('wait(', 'MockWait(').replace('type(msg)', 'msg.kind')
    code = code.replace('msg.GetResponseCode()', 'msg.code').replace('msg.GetString()', 'msg.body')
    safe = current_product(ROOT, "source/d29a3.brs").read_text(encoding="utf-8").split("function SafeStr(", 1)[1]
    code += "\nfunction SafeStr(" + safe.split("end function", 1)[0] + "end function\n"
    code += """
function MockWait(ms, port)
    m.fake.delay = ms
    if m.code = 0 then return invalid
    kind = "roUrlEvent"
    if m.code = -1 then kind = "other"
    return {kind:kind, code:m.code, body:m.body}
end function
sub Main()
"""
    for action, send, status, body, _ in CASES:
        code += f'''
    m.fake = {{
        delay: 0, canceled: false
        SetMessagePort: sub(p)
        end sub
        SetUrl: sub(u)
            m.url = u
        end sub
        AddHeader: sub(k,v)
        end sub
        AsyncGetToString: function()
            return {str(send).lower()}
        end function
        AsyncPostFromString: function(b)
            return {str(send).lower()}
        end function
        AsyncCancel: sub()
            m.canceled = true
        end sub
    }}
    m.top = {{generation: 42, action: "{action}", bridgeHost:"fixture"}}
    m.code = {status}
    m.body = "{json.dumps(body).replace('"', '""')}"
    RunBridgeTask()
    print FormatJson({{result:m.top.result, delay:m.fake.delay, canceled:m.fake.canceled}})
'''
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "test.brs").write_text(code + "end sub\n")
        lines = subprocess.check_output([BRS, "test.brs"], cwd=tmp, text=True, timeout=20)
    failures = []
    for i, (case, line) in enumerate(zip(CASES, lines.splitlines(), strict=True)):
        action, send, status, _, expected = case
        if historical:
            expected = BASELINE_ERRORS.get(expected, expected)
        data = json.loads(line)
        result = data["result"]
        actual = "ok" if result["ok"] else result["error"]
        delay = {"stop": 1200, "ping": 2000, "session": 18000}.get(action, 0) if send else 0
        if (actual, result["generation"], data["delay"], data["canceled"]) != (
                expected, 42, delay, expected == "timeout"):
            failures.append(i)
    return failures


if __name__ == "__main__":
    old = revision_bytes(ROOT, BASELINE, BRIDGE_TASK).decode("utf-8")
    current = current_product(ROOT, BRIDGE_TASK).read_text(encoding="utf-8")
    for label, source, expected in [("69f16db", old, list(range(6))), ("actual", current, [])]:
        failed = simulate(source, historical=label == "69f16db")
        print(label, len(CASES), "casos, índices fallidos", failed)
        if failed != expected:
            raise AssertionError(failed)
