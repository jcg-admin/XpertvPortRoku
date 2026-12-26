"""Ejecuta la tarea OTA y el consumidor con transporte y registro sintéticos."""
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
from project_management_source_paths import revision_app

APP = "xupertv-roku/"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
BRS = shutil.which("brs") or ROOT.parent / ".xpr/node_modules/.bin/brs"
SOURCES = {
    "components/Tasks/OtaKitTask.brs": ("RunOtaCheck", "ParseManifestBuild"),
    "components/29bd4.brs": ("OnOtaDone",),
    "source/d29a3.brs": ("SafeStr", "IsValidStr"),
    "source/a7f19.brs": ("AsInt",),
    "source/72ab4.brs": ("v4a26", "v4a21_resetCache"),
}

HARNESS = """
function v4a21() as Object
    return {kitVersion: 2}
end function
function v4a25() as Object
    return m.session
end function
function v4a21_activeKv() as String
    return "current"
end function
function FetchOtaText(url as String, timeoutMs as Integer) as String
    m.waits = m.waits + timeoutMs.ToStr() + "/"
    if timeoutMs = 7000 then return m.payload
    return m.manifest
end function
function v4a21_saveOta(raw as String) as Object
    if raw = "reject" then return {ok: false}
    if raw = "same" then return {ok: true, updated: false, kit: {kitVersion: 2, kv: "current"}}
    return {ok: true, updated: true, kit: {kitVersion: 3, kv: raw}}
end function
sub Api_ClearPreferredPortalHost()
    m.clears++
end sub
sub RegisterAccount()
    m.renewals++
end sub
sub RunCase(payload as String, manifest as String, force as Boolean, busy as Boolean)
    m.payload = payload
    m.manifest = manifest
    m.session = {userId: "test", kv: "current"}
    m.waits = ""
    m.top = {forceRenew: force}
    m.renewing = busy
    m.otaChecking = true
    m.clears = 0
    m.renewals = 0
    RunOtaCheck()
    m.otaTask = m.top
    m.top = {}
    if m.otaTask.done then OnOtaDone({})
    if m.otaChecking then print "ERROR"
    print "RESULT " + m.otaTask.status + "|" + m.top.otaInfo + "|" + m.waits + m.clears.ToStr() + "/" + m.renewals.ToStr()
end sub
sub Main()
    m.session = {}
    print "RESULT " + v4a26().ToStr()
    m.session = {userId: "test", kv: "old"}
    print "RESULT " + v4a26().ToStr()
    m.session.kv = "current"
    print "RESULT " + v4a26().ToStr()
"""
CASES = [
    # Respuesta, estado, mensaje, forzar, ocupado, limpiezas y altas.
    ("reject", "kit_invalido", "kit rechazado", False, False, "0/0"),
    ("", "error_red", "sin red", False, False, "0/0"),
    ("same", "ok_al_dia", "al dia", True, False, "0/0"),
    ("current", "ok_actualizado", "actualizado v3", False, False, "1/0"),
    ("current", "ok_actualizado", "actualizado v3", True, False, "1/1"),
    ("new", "ok_actualizado", "actualizado v3", False, False, "1/1"),
    ("new", "ok_actualizado", "actualizado v3", False, True, "1/0"),
]


def run(revision):
    program = []
    for path, names in SOURCES.items():
        source = (subprocess.check_output(["git", "show", revision + ":" + revision_app(ROOT, revision) + "/" + path],
                                          cwd=ROOT, encoding="utf-8") if revision else
                  (ROOT / APP / path).read_text(encoding="utf-8"))
        for name in names:
            matches = re.findall(rf"^(?:sub|function) {name}\(.*?^end (?:sub|function)\b",
                                 source, re.M | re.S)
            if len(matches) != 1:
                raise ValueError(name)
            program.append(matches[0])
    program.append(HARNESS)
    expected = ["false", "false", "true"]
    for raw, state, text, force, busy, counts in CASES:
        for manifest in ("", "build_version=49", "build_version=50"):
            program.append(f'RunCase("{raw}", "{manifest}", {force}, {busy})')
            suffix = " · ZIP v50 disponible en GitHub" if manifest.endswith("50") else ""
            expected.append(f"{state}|{text}{suffix}|7000/5000/{counts}")
    program.append("end sub")
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "ota.brs").write_text("\n".join(program), encoding="utf-8")
        Path(tmp, "manifest").write_text("build_version=49\n", encoding="utf-8")
        result = subprocess.run([BRS, "ota.brs"], cwd=tmp, check=True,
                                capture_output=True, encoding="utf-8", timeout=20)
    lines = result.stdout.splitlines()
    actual = [s[7:] for s in lines if s.startswith("RESULT ")]
    if "ERROR" in lines or len(actual) != len(expected):
        raise AssertionError((len(actual), result.stderr, lines[:5]))
    differences = [(x, y) for x, y in zip(actual, expected) if x != y]
    print(revision or "Actual", len(actual), "casos,", len(differences), "diferencias")
    for x, y in differences:
        print("Observado", x, "Esperado", y)
    if revision:
        if len(differences) != 3 or any(x.replace("kit_invalido|al dia", "kit_invalido|kit rechazado") != y
                                       for x, y in differences):
            raise AssertionError("No se reprodujo N-01 de forma aislada")
    elif differences:
        raise AssertionError("Regresión OTA")


if __name__ == "__main__":
    run(BASE)
    run(None)
