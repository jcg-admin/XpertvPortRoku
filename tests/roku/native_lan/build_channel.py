"""Empaqueta fuentes diagnósticas; no hace sideload ni comunica con el Roku."""
import argparse
import hashlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
from serve_lan import peer

ROOT = Path(__file__).resolve().parent / "channel"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lan-ip", type=peer, required=True)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if not 1024 <= args.port <= 65535:
        parser.error("Puerto 1024–65535")
    with ZipFile(args.output, "x") as target:
        for path in sorted(ROOT.rglob("*")):
            if not path.is_file():
                continue
            name = path.relative_to(ROOT).as_posix()
            data = path.read_bytes()
            if name == "source/config.brs":
                data = ('function FixtureOrigin() as String\n'
                        f'    return "http://{args.lan_ip}:{args.port}"\n'
                        'end function\n').encode()
            target.writestr(ZipInfo(name), data, ZIP_DEFLATED, 6)
    print(hashlib.sha256(args.output.read_bytes()).hexdigest(), args.output)


if __name__ == "__main__":
    main()
