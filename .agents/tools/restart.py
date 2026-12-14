"""WS05. Distingue reinicio de tarea, regresión de secuencia y respuesta tardía."""
import subprocess
import tempfile
from pathlib import Path

from windows_hls import BRS, PROXY, ROOT, playlist, program

BASE = "d0209804e317fe05762c0e704623d83b21ffddd8"


def cases():
    first = playlist([90, 91], 900)
    stable = playlist([90, 91], 0)
    old = playlist([1, 2], 0)
    stale = playlist([1, 2], 0, [1], 12)
    stale[1] = "#EXT-X-TARGETDURATION:2"
    stale = ["#EXTINF:2," if line == "#EXTINF:5," else line for line in stale]
    fresh = playlist([92], 902)
    newer = playlist([90, 91, 92], 0)
    yield "inicial", [first] * 3, 2, stable
    yield "retroceso", [old] * 3, 2, stable
    yield "sin datos", [[], [], []], 2, stable
    yield "sin segmentos", [stale[:4]] * 3, 2, stable
    yield "atrasada", [stale] * 3, 2, stable
    yield "intercalada", [stale, fresh, stale], 3, newer
    yield "continuidad", [fresh, old, fresh], 3, newer
    yield "nueva tarea", [old] * 3, 2, playlist([1, 2], 0)
    yield "nuevo contador", [playlist([3], 2)] * 3, 3, playlist([1, 2, 3], 0)


def run(label, source):
    probes = list(cases())
    tests = [("A" if i < 7 else "B", reads, size, expected)
             for i, (_, reads, size, expected) in enumerate(probes)]
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "restart.brs").write_text(program(source, tests))
        output = subprocess.check_output([BRS, "restart.brs"], cwd=tmp, text=True, timeout=20)
    prefix, *groups = output.strip().split("@")
    if prefix:
        raise ValueError(prefix)
    failed = []
    for (name, _, count, expected), group in zip(probes, groups, strict=True):
        stats, *received = group.strip().splitlines()
        if stats != f"3/{count}" or received != expected:
            failed.append(name)
            print(label, name, "FALLÓ", stats, received)
        else:
            print(label, name, "OK", stats)
    return failed


if __name__ == "__main__":
    baseline = subprocess.check_output(["git", "show", f"{BASE}:{PROXY.relative_to(ROOT)}"],
                                       cwd=ROOT, text=True)
    print("brs", subprocess.check_output([BRS, "--version"], text=True).strip())
    before = run(BASE, baseline)
    after = run("actual", PROXY.read_text())
    print("Diferencias", before, after)
    if before != ["sin segmentos", "atrasada", "intercalada", "continuidad"] or after:
        raise AssertionError((before, after))
