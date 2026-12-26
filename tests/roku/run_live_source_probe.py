"""Caracteriza la ruta Live de una aplicación Roku verificada, sin red."""
import argparse
from xml.etree import ElementTree
from hashlib import sha256
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".agents/tools/roku"))
from source_locator import alternatives
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "build/roku-only"))
from run_candidate_probes import routines  # noqa: E402


def run(archive, brs, expected_sha):
    """Ejecuta proxy y parser exactos, sustituyendo sólo el transporte."""
    if sha256(archive.read_bytes()).hexdigest() != expected_sha:
        raise ValueError("Archive SHA-256 mismatch")
    if subprocess.check_output([str(brs), "--version"], text=True).strip() != "0.45.0":
        raise ValueError("Expected brs 0.45.0")
    with ZipFile(archive) as book:
        manifest = ElementTree.fromstring(book.read("components/Tasks/ManifestProxy.xml"))
        allowed = {"pkg:/components/Tasks/68d2f.brs", "pkg:/components/Tasks/manifest_proxy.brs"}
        (uri,) = [script.get("uri") for script in manifest.findall("script") if script.get("uri") in allowed]
        proxy = book.read(uri.removeprefix("pkg:/"))
        (parser_member,) = [name for name in book.namelist()
                            if name in alternatives("source/b540f.brs")]
        parser = book.read(parser_member)
    program = b"\n".join((
        routines(proxy, "AccumulateAndBuild", "IngestManifest", "IsSegmentLine", "AddSeg", "SegKey"),
        routines(parser, "HlsAttributes", "HlsVideoCodec", "HlsParseVariants", "HlsCatalogLabel"),
        (HERE / "check_value.brs").read_bytes(),
        (HERE / "fixtures/live-source/proxy.brs").read_bytes(),
    ))
    with TemporaryDirectory(prefix="xpr-live-") as path:
        root = Path(path)
        (root / "manifest").write_text("title=Live source probe\nmajor_version=1\n")
        target = root / "probe.brs"
        target.write_bytes(program)
        result = subprocess.run([str(brs), "-r", path, str(target)], capture_output=True,
                                text=True, check=True, timeout=30)
    if (result.stderr or len(re.findall(r"(?m)^PASS ", result.stdout)) != 18
            or re.search(r"(?m)^FAIL ", result.stdout)
            or result.stdout.splitlines()[-1:] != ["FAILURES= 0"]):
        raise ValueError(result.stdout + result.stderr)
    return result.stdout


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--sha256", required=True)
    args = cli.parse_args()
    print(run(args.archive, args.brs.resolve(strict=True), args.sha256), end="")
