"""Genera ZIP local o sirve dos fixtures por IP privada explícita."""
import argparse
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import ipaddress
import json
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parent
RFC1918 = tuple(ipaddress.ip_network(n) for n in
                ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))
MIME = {"duration.ts": "video/mp2t", "synthetic.srt": "application/x-subrip; charset=utf-8"}


def private_addr(text):
    value = ipaddress.IPv4Address(text)
    if not any(value in block for block in RFC1918):
        raise argparse.ArgumentTypeError("IPv4 RFC1918 requerida")
    return str(value)


def verified_bundle():
    record = json.loads((ROOT / "identities.json").read_bytes())
    assets = {}
    for name, expected in record["files"].items():
        path = ROOT / name
        if not path.resolve().is_relative_to(ROOT) or path.is_symlink():
            raise ValueError(name)
        raw = path.read_bytes()
        if hashlib.sha256(raw).hexdigest() != expected:
            raise ValueError("SHA incorrecto: " + name)
        if name in ("media/duration.ts", "media/synthetic.srt"):
            assets["/" + name] = raw, MIME[path.name], expected
    if len(assets) != 2:
        raise ValueError("Población de medios incorrecta")
    return record, assets


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.serve_asset(True)

    def do_HEAD(self):
        self.serve_asset(False)

    def serve_asset(self, body):
        if self.client_address[0] != self.server.client:
            self.send_error(403)
            return
        entry = self.server.assets.get(self.path)
        if entry is None:
            self.send_error(404)
            return
        raw, mime, digest = entry
        size = len(raw)
        first, last = 0, size - 1
        ranges = self.headers.get_all("Range", [])
        if ranges:
            match = re.fullmatch(r"bytes=([0-9]{1,12})-([0-9]{0,12})", ranges[0])
            if len(ranges) == 1 and match:
                first = int(match[1])
                last = min(int(match[2]), size - 1) if match[2] else size - 1
            if len(ranges) != 1 or not match or last < first:
                self.send_response(416)
                self.send_header("Content-Range", f"bytes */{size}")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
        self.send_response(206 if ranges else 200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(last - first + 1))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("ETag", f'"{digest}"')
        self.send_header("Cache-Control", "no-store")
        if ranges:
            self.send_header("Content-Range", f"bytes {first}-{last}/{size}")
        self.end_headers()
        if body:
            self.wfile.write(raw[first:last + 1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=["build", "serve"])
    parser.add_argument("--ip", required=True, type=private_addr)
    parser.add_argument("--client", type=private_addr)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if not 1024 <= args.port <= 65535:
        parser.error("Puerto fuera de rango")
    record, assets = verified_bundle()
    if args.operation == "build":
        if args.output is None:
            parser.error("build requiere --output")
        with ZipFile(args.output, "x") as package:
            for item in sorted(record["files"]):
                if not item.startswith("channel/"):
                    continue
                name = item.removeprefix("channel/")
                data = (ROOT / item).read_bytes()
                if name == "source/lab_origin.brs":
                    data = ('function LabOrigin() as String\n'
                            f'    return "http://{args.ip}:{args.port}"\n'
                            'end function\n').encode()
                package.writestr(ZipInfo(name), data, ZIP_DEFLATED, 6)
        print(hashlib.sha256(args.output.read_bytes()).hexdigest())
    else:
        if args.client is None or args.client == args.ip:
            parser.error("serve requiere --client privado distinto del anfitrión")
        with ThreadingHTTPServer((args.ip, args.port), Handler) as server:
            server.client, server.assets = args.client, assets
            server.serve_forever()


if __name__ == "__main__":
    main()
