"""Ejecuta regresiones HLS sobre las funciones presentes en el ZIP de producto."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from run_candidate_probes import routines, ROKU



def proxy_routines(source):
    """Incluye las dependencias presentes en el perfil, sin simular lógica."""
    names = ["AccumulateAndBuild"]
    if b"function NeedsNativeMediaLayout(" in source:
        names.append("NeedsNativeMediaLayout")
    return routines(source, *names)

def run(program, fixture, count, brs):
    checker = (ROKU / "check_value.brs").read_bytes()
    with tempfile.TemporaryDirectory(prefix="xpr-hls-") as work:
        root = Path(work)
        (root / "manifest").write_text("title=HLS variant probes\nmajor_version=1\n")
        script = root / "variants.brs"
        script.write_bytes(b"\n".join((program, (HERE / fixture).read_bytes(), checker)))
        result = subprocess.run([str(brs.resolve(strict=True)), "-r", work, str(script)],
                                capture_output=True, check=True, text=True, timeout=30)
    print(result.stdout, end="")
    if (result.stderr or len(re.findall(r"(?m)^PASS ", result.stdout)) != count
            or re.search(r"(?m)^FAIL ", result.stdout)):
        raise SystemExit("Unexpected HLS results: " + result.stderr)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("input", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    if args.input.is_dir():
        source = (args.input / "source/b540f.brs").read_bytes()
        player = (args.input / "components/5ac93.brs").read_bytes()
        proxy = (args.input / "components/Tasks/68d2f.brs").read_bytes()
    else:
        with ZipFile(args.input) as archive:
            source = archive.read("source/b540f.brs")
            player = archive.read("components/5ac93.brs")
            proxy = archive.read("components/Tasks/68d2f.brs")
    program = routines(source, "HlsAttributes", "HlsVideoCodec", "HlsParseVariants", "HlsCatalogLabel",
                       "HlsCodecSupported", "HlsVariantUrl", "HlsSelectVariant")
    run(program, "variant_fixture.brs", 20, args.brs)
    run(routines(player, "TryStartVod", "StreamFormatForUrl", "OnVodHostPicked"), "player_fixture.brs", 11, args.brs)
    run(program + proxy_routines(proxy), "proxy_fixture.brs", 4, args.brs)
    print("SUMMARY HLS 35 PASS 0 FAIL")


if __name__ == "__main__":
    main()
