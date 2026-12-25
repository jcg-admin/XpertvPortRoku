"""Sirve sólo fixtures congelados a un cliente IPv4 privado explícito."""
import argparse
import hashlib
import ipaddress
import json
import re
from time import monotonic_ns, time_ns
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent
MIME = {".m3u8": "application/vnd.apple.mpegurl", ".ts": "video/mp2t",
        ".srt": "application/x-subrip; charset=utf-8"}
PRIVATE = [ipaddress.ip_network(x) for x in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")]


def peer(value):
    address = ipaddress.IPv4Address(value)
    if not any(address in net for net in PRIVATE):
        raise argparse.ArgumentTypeError("Se requiere una dirección IPv4 privada RFC1918")
    return str(address)


def load_assets():
    records = json.loads((ROOT / "media-manifest.json").read_bytes())["files"]
    assets = {}
    for name, expected in records.items():
        path = ROOT / name
        if not path.resolve().is_relative_to(ROOT / "media") or path.is_symlink():
            raise ValueError(f"Ruta no publicada: {name}")
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != expected["sha256"] or len(data) != expected["bytes"]:
            raise ValueError(f"Identidad incorrecta: {name}")
        assets["/" + name] = (data, MIME[path.suffix], expected["sha256"])
    return assets


def interval(header, size):
    if header is None:
        return 0, size - 1, False
    match = re.fullmatch(r"bytes=([0-9]{0,12})-([0-9]{0,12})", header)
    if match is None or not any(match.groups()):
        raise ValueError()
    a, b = match.groups()
    if not a:
        suffix = int(b)
        if not suffix:
            raise ValueError()
        return max(0, size - suffix), size - 1, True
    first, last = int(a), min(int(b), size - 1) if b else size - 1
    if first > last:
        raise ValueError()
    return first, last, True


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        """No registra direcciones, cabeceras privadas ni consultas."""

    def telemetry(self, started, asset, code, sent=0, byte_range=None):
        sink = getattr(self.server, "telemetry", None)
        if sink is not None:
            sink(json.dumps({
                "utc_ms": time_ns() // 1_000_000,
                "elapsed_ms": (monotonic_ns() - started) // 1_000_000,
                "method": self.command, "asset": asset, "status": code,
                "bytes_written": sent, "range": byte_range,
            }, separators=(",", ":")))

    def do_HEAD(self):
        self.reply(False)

    def do_GET(self):
        self.reply(True)

    def reply(self, send_body):
        if self.client_address[0] != self.server.client:
            self.send_error(403)
            return
        started = monotonic_ns()
        asset = urlsplit(self.path).path
        entry = self.server.assets.get(asset)
        if not entry:
            self.send_error(404)
            return
        data, mime, digest = entry
        try:
            start, end, ranged = interval(self.headers.get("Range"), len(data))
        except ValueError:
            self.send_response(416)
            self.send_header("Content-Range", f"bytes */{len(data)}")
            self.send_header("Content-Length", "0")
            self.end_headers()
            self.telemetry(started, asset, 416)
            return
        self.send_response(206 if ranged else 200)
        self.send_header("Content-Type", mime)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Cache-Control", "no-store")
        self.send_header("ETag", '"' + digest + '"')
        if ranged:
            self.send_header("Content-Range", f"bytes {start}-{end}/{len(data)}")
        self.send_header("Content-Length", str(end - start + 1))
        self.end_headers()
        sent = 0
        if send_body:
            try:
                sent = self.wfile.write(data[start:end + 1])
            except (BrokenPipeError, ConnectionResetError):
                self.telemetry(started, asset, 0, byte_range=[start, end] if ranged else None)
                return
        self.telemetry(started, asset, 206 if ranged else 200, sent,
                       [start, end] if ranged else None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bind", required=True, type=peer)
    parser.add_argument("--client-ip", required=True, type=peer)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--trace", required=True, type=Path)
    args = parser.parse_args()
    if not 1024 <= args.port <= 65535 or args.bind == args.client_ip:
        parser.error("Puerto 1024–65535 y dos direcciones distintas")
    with args.trace.open("x", encoding="utf-8") as log, \
            ThreadingHTTPServer((args.bind, args.port), Handler) as server:
        server.client = args.client_ip
        server.assets = load_assets()
        server.telemetry = lambda line: print(line, file=log, flush=True)
        print("Servidor diagnóstico listo.", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
