"""T05, M-02. Prueba local de ventanas HLS del proxy de Roku."""
import argparse
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROXY = ROOT / "XuperTV Roku vmanguangua fixed/components/Tasks/68d2f.brs"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"
STARTS = (10, 11, 11, 12, 13)
TRANSITIONS = (14, 17)
MARK = "#EXT-X-DISCONTINUITY"


def playlist(start, sequence, transitions):
    lines = ["#EXTM3U", "#EXT-X-TARGETDURATION:5", f"#EXT-X-MEDIA-SEQUENCE:{sequence}"]
    for segment in range(start, start + 6):
        if segment in transitions:
            lines.append(MARK)
        lines.extend(["#EXTINF:5,", f"{segment}.ts"])
    return lines


def program(source):
    # Se sustituye únicamente la descarga. El proxy hace tres lecturas por petición.
    init = source[source.index("    m.segKeys  = []"):source.index("    while true")]
    code = source[source.index("function AccumulateAndBuild("):source.index("function FetchManifest(")]
    code += """
function FetchManifest(url as String, headers as Object) as String
    m.reads = m.reads + 1
    return m.fixture
end function
sub Main()
    m.candUrls = ["local"]
    m.candHeaders = [{}]
    m.candIdx = 0
""" + init
    for start in STARTS:
        fixture = " + Chr(10) + ".join(json.dumps(line) for line in playlist(start, start, TRANSITIONS))
        code += f"""
    m.reads = 0
    m.fixture = {fixture} + Chr(10)
    body = AccumulateAndBuild()
    print "@" + m.reads.ToStr() + "/" + m.segKeys.Count().ToStr()
    print body
"""
    return code + "end sub\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--expect-fixed", action="store_true", help="Exigir las marcas en su posición.")
    args = parser.parse_args()
    source = PROXY.read_bytes()
    print("SHA-256", PROXY.relative_to(ROOT), hashlib.sha256(source).hexdigest())
    print("brs", subprocess.check_output([BRS, "--version"], text=True).strip())
    with tempfile.TemporaryDirectory() as directory:
        Path(directory, "test.brs").write_text(program(source.decode()), encoding="utf-8")
        output = subprocess.check_output([BRS, "test.brs"], cwd=directory, text=True, timeout=20)
    parts = output.strip().split("@")
    if parts[0] or len(parts) != len(STARTS) + 1:
        raise AssertionError(output)
    failures = 0
    for index, (start, part) in enumerate(zip(STARTS, parts[1:]), 1):
        stats, *body = part.strip().splitlines()
        seq = start - STARTS[0]
        expected = playlist(start, seq, TRANSITIONS)
        if stats != f"3/{6 + seq}" or body != playlist(start, seq, TRANSITIONS if args.expect_fixed else ()):
            failures += 1
        print(f"Ventana {index}, {start}–{start+5}, secuencia {seq}, lecturas/acumulados {stats}, "
              f"marcas esperadas {expected.count(MARK)}, observadas {body.count(MARK)}")
        print(" | ".join(body))
    if failures:
        raise AssertionError(f"{failures} ventanas fuera del resultado exigido")
    print("Contrato de continuidad satisfecho" if args.expect_fixed else "M-02 reproducido en las cinco ventanas")


if __name__ == "__main__":
    main()
