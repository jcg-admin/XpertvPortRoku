"""Contrasta una captura M-02 y ejecuta callbacks de recuperación con tiempo lógico."""
import argparse
from hashlib import sha256
from pathlib import Path
import subprocess
import sys
import tempfile

from windows_hls import BRS, PROXY, ROOT, playlist, program

BASE = "5650277f8bdb12a88536b7eaa0b4b86912c12211"
HARNESS = "49143032a9791628b64c8f51df9cb39f4f96a76c"
HISTORY = "69f16dbf8b92c69e951904a8552827864980c98d"
CAPTURE = "b28f50ddd6022ea2aeecb09ba46e8ed1b145a4bd9bf05f3796c48edd5c5d5562"


def git(rev, path):
    return subprocess.check_output(["git", "show", rev + ":" + str(path)], cwd=ROOT)


def provenance(capture):
    raw = git(HARNESS, "research/windows_hls.py")
    if sha256(raw).hexdigest() != "9f1e31bb0f0bc5e06123313815b5e921f8acd666d225d20cdac6c9d4167fffe8":
        raise ValueError("Arnés no reconocido")
    print("Arnés", HARNESS, sha256(raw).hexdigest())
    script = ROOT / ".agents/tools/windows_hls.py"
    historical_path = ROOT / "research/windows_hls.py"
    # Ejecutar el blob fijado sin modificar el árbol ni su resolución de rutas.
    historical = [sys.executable, "-B", "-c", f"__file__={str(historical_path)!r}\n" + raw.decode()]
    output = None
    for command in [historical, [sys.executable, "-B", script]]:
        result = subprocess.run(command + ["--historical"], cwd=ROOT, capture_output=True,
                                timeout=40)
        if (result.returncode != 1 or sha256(result.stdout).hexdigest() != CAPTURE
                or result.stderr.decode().strip() != "20 ventanas fuera del contrato"):
            raise ValueError("Resultado histórico distinto")
        output = result.stdout
    source = git(HISTORY, PROXY.relative_to(ROOT))
    if not output.splitlines()[0].endswith(sha256(source).hexdigest().encode()):
        raise ValueError("Entrada no identificada")
    print("Proxy", HISTORY, sha256(source).hexdigest())
    print("Salida reproducida por dos arneses", CAPTURE, len(output), "bytes")
    if capture:
        if capture.read_bytes() != output:
            raise ValueError("La captura local difiere de la reconstrucción")
        print("Captura local comprobada byte por byte")


FIXTURE = """
function NodeEvent(id, generation, kind)
    node = {id:id, generation:generation, kind:kind,
        isSameNode: function(other)
            return m.id = other.id
        end function
    }
    return {node:node,
        GetRoSGNode: function()
            return m.node
        end function
        GetData: function()
            return true
        end function
    }
end function
function SafeStr(value)
    return value
end function
function PROXY_PORT()
    return 1234
end function
sub PlayUrl(url, headers)
    m.action = "proxy"
    if url = "direct" then m.action = "direct"
end sub
sub RecoveryQueue(reason)
    m.action = reason
end sub
sub PlayLiveItem(idx, full)
    m.action = "retry"
end sub
function RecoveryEligible(idx)
    return false
end function
sub Main()
    m.gridIdx = 0
    m.items = [{}]
    m.liveGen = 7
    m.streamHeaders = {}
    m.lastDirectUrl = "direct"
    m.recoveryGeneration = 7
    m.recoveryWasPlaying = true
"""


def methods(source, names):
    result = ""
    for name in names:
        start = source.index("sub " + name + "(")
        result += source[start:source.index("end sub", start)] + "end sub\n"
    return result


# Instante lógico (ms), observador, estado, nodo vigente, emisor, generación, señal, acción.
EVENTS = [
    (15000, "Watch", "LOADING", 1, 1, 7, "startup", "timeout_startup"),
    (15000, "Watch", "PLAYING", 0, 1, 7, "startup", "-"),
    (15001, "Watch", "PLAYING", 2, 1, 7, "startup", "-"),
    (35000, "Watch", "PLAYING", 2, 2, 7, "buffering", "timeout_buffering"),
    (35001, "Watch", "PLAYING", 2, 1, 6, "startup", "-"),
    (35002, "Watch", "IDLE", 0, 1, 7, "startup", "-"),
    (35050, "Transition", "RECOVERING", 4, 3, 7, "", "-"),
    (35051, "Transition", "RECOVERING", 4, 4, 7, "", "retry"),
    (35052, "Transition", "RECOVERING", 0, 4, 7, "", "-"),
    (35053, "Ready", "LOADING", 6, 5, 7, "", "-"),
    (35054, "Error", "LOADING", 6, 5, 7, "", "-"),
    (35055, "Ready", "LOADING", 6, 6, 7, "", "proxy"),
    (35056, "Error", "LOADING", 6, 6, 7, "", "direct"),
    (35057, "Ready", "LOADING", 6, 5, 6, "", "-"),
    (35058, "Error", "IDLE", 0, 6, 7, "", "-"),
]


def execute(baseline):
    def read(name):
        path = PROXY.parents[1] / name
        return git(BASE, path.relative_to(ROOT)).decode() if baseline else path.read_text()
    code = methods(read("17c82.brs"), ["OnRecoveryWatch", "OnRecoveryTransition"])
    code += methods(read("5ac93.brs"), ["OnProxyReady", "OnProxyError"]) + FIXTURE
    for ms, kind, state, owner, sender, generation, reason, _ in EVENTS:
        field = {"Watch": "watchTimer", "Transition": "recoveryTimer"}.get(kind, "proxyTask")
        callback = ("OnProxy" if field == "proxyTask" else "OnRecovery") + kind
        node = f'NodeEvent({owner}, 7, "").node' if owner else "invalid"
        code += f'''
    m.recoveryState = "{state}"
    m.recoveryRetryUsed = false
    m.{field} = {node}
    m.action = "-"
    {callback}(NodeEvent({sender}, {generation}, "{reason}"))
    print "{ms} " + m.action
'''
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "events.brs").write_text(code + "end sub\n")
        result = subprocess.check_output([BRS, "events.brs"], cwd=tmp, text=True, timeout=20)
    failures = []
    for event, line in zip(EVENTS, result.splitlines(), strict=True):
        ms, kind, state, owner, sender, generation, _, expected = event
        ok = line == f"{ms} {expected}"
        print(kind, state, owner, sender, generation, line, "OK" if ok else "FALLO")
        if not ok:
            failures.append(ms)
    return failures


def clock():
    # Tiempos de observación en segundos, controlados sin espera real.
    observations = [(0, playlist([90, 91], 900)), (5, playlist([1, 2], 0)),
                    (10, []), (15, playlist([2, 3], 1)), (20, playlist([3, 4], 2))]
    stable = playlist([90, 91], 0)
    tests = []
    for case in ("atraso", "reinicio"):
        for time, lines in observations:
            tests.append((case, time, [lines] * 3, 2, stable))
        if case == "atraso":
            tests.append((case, 25, [playlist([92], 902)] * 3, 3, playlist([90, 91, 92], 0)))
    # A los 25 s el sucesor permite continuar. En la rama de reinicio,
    # sin una nueva tarea, la respuesta de secuencia baja sigue descartada.
    tests.append(("reinicio", 25, [playlist([4, 5], 3)] * 3, 2, stable))
    tests.append(("nueva", 25, [playlist([4, 5], 3)] * 3, 2, playlist([4, 5], 0)))
    # Contrafactual de un reinicio incondicional a los 20 s.
    tests.append(("umbral", 20, [observations[-1][1]] * 3, 2, playlist([3, 4], 0)))
    cases = [(label, reads, size, expected) for label, _, reads, size, expected in tests]
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "clock.brs").write_text(program(PROXY.read_text(), cases))
        output = subprocess.check_output([BRS, "clock.brs"], cwd=tmp, text=True, timeout=20)
    prefix, *parts = output.strip().split("@")
    if prefix or parts[:5] != parts[6:11]:
        raise ValueError("El prefijo observable debe ser idéntico")
    for (label, time, _, size, expected), part in zip(tests, parts, strict=True):
        stats, *body = part.strip().splitlines()
        if stats != f"3/{size}" or body != expected:
            raise AssertionError((label, time, stats, body))
        print(label, time, "s", [line for line in body if line.endswith(".ts")])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--capture", type=Path)
    args = parser.parse_args()
    provenance(args.capture)
    clock()
    print(BASE)
    before = execute(True)
    print("actual")
    after = execute(False)
    print("Diferencias", before, after)
    if before != [15000, 15001, 35050, 35052, 35053, 35054, 35058] or after:
        raise SystemExit(1)
