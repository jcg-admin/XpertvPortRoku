"""WS05 · M-02. Ventanas sintéticas con el ensamblador real de ManifestProxy."""
import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path

from project_management_source_paths import HISTORICAL_APP

ROOT = Path(__file__).resolve().parents[2]
PROXY = ROOT / "xupertv-roku/components/VideoPlayer/hls/ManifestProxy.brs"
HISTORICAL_PROXY = ROOT / HISTORICAL_APP / "components/Tasks/68d2f.brs"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
MARK = "#EXT-X-DISCONTINUITY"


def playlist(segments, seq, marks=(), base=None, gaps=()):
    lines = ["#EXTM3U", "#EXT-X-TARGETDURATION:5", f"#EXT-X-MEDIA-SEQUENCE:{seq}"]
    if base is not None:
        lines.append(f"{MARK}-SEQUENCE:{base}")
    for segment in segments:
        if segment in marks:
            lines.append(MARK)
        lines.append("#EXTINF:5,")
        if segment in gaps:
            lines.append("#EXT-X-GAP")
        lines.append(f"{segment}.ts")
    return lines


def cases():
    # El contador local se conserva entre solicitudes de la misma sesión.
    for start in (10, 11, 11, 12, 13, 14, 15, 16, 17, 18, 23, 28, 33, 38, 39):
        segments = range(start, start + 6)
        base = int(start > 14) + int(start > 17)
        feed = playlist(segments, start, (14, 17), base or None)
        expected = playlist(segments, start - 10, (14, 17), base)
        yield "desplazamiento", [feed] * 3, min(start - 4, 24), expected

    # Reinicio de sesión, primera marca antes del primer segmento y origen alterno.
    first = playlist([70, 71], 120, [70], 9)
    yield "reinicio", [[], [], []], 0, []
    yield "reinicio", [[], [], [], [], first, first], 2, playlist([70, 71], 0, [70], 9)
    yield "reinicio", [[], [], []], 2, playlist([70, 71], 0, [70], 9)
    second = playlist([71, 72], 121, [72], 10)
    yield "reinicio", [second, first, second], 3, playlist([70, 71, 72], 0, [70, 72], 9)

    # El salto en MEDIA-SEQUENCE omite 22 y 23, no se inventan URI.
    before = playlist([20, 21], 500)
    yield "salto", [before] * 3, 2, playlist([20, 21], 0)
    after = playlist([24, 25], 504, gaps=[25])
    yield "salto", [[], after, after], 4, playlist([20, 21, 24, 25], 0, [24], 0, [25])
    # Un salto en el nombre con secuencia contigua no implica una discontinuidad.
    sparse = playlist([90, 92], 80)
    yield "nombres", [sparse] * 3, 2, playlist([90, 92], 0)
    yield "nombres", [playlist([93], 82, base=1)] * 3, 3, playlist([90, 92, 93], 0, [93], 0)


    # El orden se declara en la lista, no está codificado en el nombre.
    names = ["alpha", "beta", "gamma"]
    first = playlist(names, 700)
    yield "opacos", [first] * 3, 3, playlist(names, 0)
    newer = playlist(["beta", "gamma", "delta"], 701, ["delta"])
    yield "opacos", [newer, first, newer], 4, playlist(names + ["delta"], 0, ["delta"], 0)
    ring = playlist([98, 99, 0, 1], 1000)
    yield "rotación", [ring] * 3, 4, playlist([98, 99, 0, 1], 0)
    repeated = playlist([1, 2, 3, 0], 1003)
    yield "rotación", [repeated] * 3, 7, playlist([99, 0, 1, 2, 3, 0], 1)
    # Sin secuencia explícita, mantener la regla de los nombres numéricos.
    initial = playlist([7, 8, 9], 0)
    del initial[2]
    yield "sin-secuencia", [initial] * 3, 3, playlist([7, 8, 9], 0)
    following = playlist([9, 10], 0)
    del following[2]
    yield "sin-secuencia", [following, initial, following], 4, playlist([7, 8, 9, 10], 0)


    original = playlist([80, 81], 990)
    fallback = playlist([1, 2], 0)
    yield "alterno", [original] * 3, 2, playlist([80, 81], 0)
    yield "alterno", [[], [], []] + [fallback] * 3, 4, playlist([80, 81, 1, 2], 0, [1], 0)


def program(source, tests):
    init = source[source.index("    m.segKeys  = []"):source.index("    while true")]
    code = source[source.index("function AccumulateAndBuild("):source.index("function FetchManifest(")]
    code += """
function FetchManifest(url as String, headers as Object) as String
    m.reads = m.reads + 1
    return m.fixtures.Shift()
end function
sub Main()
"""
    previous = None
    for name, reads, _, _ in tests:
        if name != previous:
            code += init
            previous = name
        code += '    m.fixtures = []\n'
        for lines in reads:
            newline = " + Chr(10) + " if name == "desplazamiento" else " + Chr(13) + Chr(10) + "
            expression = newline.join(map(json.dumps, lines + [""]))
            code += f"    m.fixtures.Push({expression})\n"
        count = len(reads) // 3
        origins = ["local", "otro"] if name == "alterno" and count == 2 else ["local"] * count
        code += f"""
    m.candUrls = {json.dumps(origins)}
    m.candHeaders = {json.dumps([{}] * count)}
    m.candIdx = 0
    m.reads = 0
    body = AccumulateAndBuild()
    print "@" + m.reads.ToStr() + "/" + m.segKeys.Count().ToStr()
    print body
"""
    return code + "end sub\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--historical", action="store_true", help="Ejecutar el contrato sobre el código anterior.")
    parser.add_argument("--before-identity", action="store_true", help="Reproducir M-04 en la primera corrección HLS.")
    parser.add_argument("--expect-fixed", action="store_true", help="Compatibilidad. Es el modo predeterminado.")
    args = parser.parse_args()
    revision = "9bdfecd59c96db14960fd4b2ce21806301ef6874" if args.before_identity else BASE
    source = (subprocess.check_output(["git", "show", f"{revision}:{HISTORICAL_PROXY.relative_to(ROOT)}"], cwd=ROOT)
              if args.historical or args.before_identity else PROXY.read_bytes())
    tests = list(cases())[:23] if args.historical else list(cases())
    print("SHA-256", PROXY.relative_to(ROOT), hashlib.sha256(source).hexdigest())
    print("brs", subprocess.check_output([BRS, "--version"], text=True).strip())
    with tempfile.TemporaryDirectory() as directory:
        Path(directory, "test.brs").write_text(program(source.decode(), tests), encoding="utf-8")
        output = subprocess.check_output([BRS, "test.brs"], cwd=directory, text=True, timeout=20)
    parts = output.strip().split("@")
    if parts[0] or len(parts) != len(tests) + 1:
        raise AssertionError(output)
    failures = 0
    for index, ((name, reads, size, expected), part) in enumerate(zip(tests, parts[1:]), 1):
        stats, *body = part.strip().splitlines()
        good = stats == f"{len(reads)}/{size}" and body == expected
        print(index, name, "lecturas/acumulados", stats, "marcas", body.count(MARK), "OK" if good else "FALLÓ")
        if not good:
            failures += 1
            print("Esperado", expected, "obtenido", body)
    if failures:
        raise SystemExit(f"{failures} ventanas fuera del contrato")
    print(len(tests), "ventanas correctas")


if __name__ == "__main__":
    main()
