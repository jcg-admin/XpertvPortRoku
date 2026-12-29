"""Regresión de manifiesto productivo con HTTP real y MPEG-TS sintético."""

import argparse
from hashlib import sha256
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import re
import subprocess
import tempfile
from threading import Thread
from urllib.error import HTTPError
from urllib.request import ProxyHandler, build_opener

from source_locator import current_product

ROOT = Path(__file__).resolve().parents[3]
HERE = ROOT / "tests/roku"
SOURCE = current_product(ROOT, "components/VideoPlayer/hls/ManifestProxy.brs")
WINDOW_SOURCE = current_product(ROOT, "source/ManifestWindowLayout.brs")
FIXTURES = HERE / "fixtures/hls-loopback"
NAMES = [f"seg{i:02d}.ts" for i in range(4)]
CASES = {
    "brs has no roStreamSocket", "brs has no roUrlTransfer",
    "First real response adds its two segments", "Overlap response appends only new segments",
    "Old response does not rewind sequence", "Output window contains four segments",
    "Local window begins at sequence zero",
}


def playlist(names, sequence):
    """Arma una ventana HLS sintética de segmentos de dos segundos."""
    text = (f"#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:2\n"
            f"#EXT-X-MEDIA-SEQUENCE:{sequence}\n")
    return (text + "".join(f"#EXTINF:2.0,\n{name}\n" for name in names)).encode()


def run(brs, decoder, *, missing_third_segment=False):
    """Prueba la composición en BRS; el adaptador Python ejerce el HTTP."""
    media = {name: (FIXTURES / name).read_bytes() for name in NAMES}
    original = {name: digest for digest, name in
                (line.split() for line in (FIXTURES / "SHA256SUMS").read_text().splitlines())}
    if original != {name: sha256(raw).hexdigest() for name, raw in media.items()}:
        raise ValueError("Unexpected synthetic segment bytes")
    bodies = {"/" + name: raw for name, raw in media.items()}
    bodies.update({"/one.m3u8": playlist(NAMES[:2], 0), "/two.m3u8": playlist(NAMES[1:], 1)})
    requests = []
    failed_path = "/" + NAMES[2] if missing_third_segment else None

    class FixtureHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path == failed_path:
                requests.append([self.path, self.client_address[0], 404])
                self.send_error(404)
                return
            data = bodies.get(self.path)
            if data is None:
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/vnd.apple.mpegurl"
                             if self.path.endswith(".m3u8") else "video/mp2t")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            requests.append([self.path, self.client_address[0], 200])

        def log_message(self, format, *args):
            pass

    handler = ThreadingHTTPServer(("127.0.0.1", 0), FixtureHandler)
    worker = Thread(target=handler.serve_forever, daemon=True)
    worker.start()
    origin = f"http://127.0.0.1:{handler.server_address[1]}"
    client = build_opener(ProxyHandler({}))

    def get(path):
        if path not in bodies:
            raise ValueError("Unregistered loopback path")
        with client.open(origin + path, timeout=5) as response:
            if response.geturl() != origin + path or response.status != 200:
                raise ValueError("Unexpected HTTP response")
            return response.read()

    try:
        with tempfile.TemporaryDirectory(prefix="xpr-hls-loopback-") as tmp:
            package = Path(tmp)
            (package / "manifest").write_text(
                "title=XPR HLS loopback\nmajor_version=1\nminor_version=0\nbuild_version=0\n")
            (package / "origin.txt").write_text(origin + "/playlist.m3u8")
            for tag in ("one", "two"):
                (package / f"response-{tag}.m3u8").write_bytes(get(f"/{tag}.m3u8"))
            program = subprocess.run([str(brs), "-r", tmp, str(HERE / "check_value.brs"),
                                      str(WINDOW_SOURCE), str(SOURCE), str(FIXTURES / "scenarios.brs")],
                                     text=True, capture_output=True, check=False, timeout=25)
        labels = [json.loads(line[5:])["label"] for line in program.stdout.splitlines()
                  if line.startswith("PASS ")]
        if (program.returncode or program.stderr or set(labels) != CASES or len(labels) != len(CASES)
                or program.stdout.splitlines().count("FAILURES= 0") != 1):
            raise ValueError(f"Incomplete production window oracles: {program.stdout}\n{program.stderr}")
        emitted = program.stdout.split("BEGIN_MANIFEST\n", 1)[1].split("END_MANIFEST", 1)[0]
        if [line.strip() for line in emitted.splitlines() if line.strip() and not line.startswith("#")] != NAMES:
            raise ValueError("Invalid emitted segment order or URI")
        bodies["/derived.m3u8"] = emitted.encode()
        if get("/derived.m3u8") != emitted.encode():
            raise ValueError("Different playlist delivered")
        decoded = 0
        stop = None
        for name in NAMES:
            try:
                data = get("/" + name)
            except HTTPError as error:
                if "/" + name != failed_path or error.code != 404:
                    raise
                stop = "segment_transfer"
                break
            if data != media[name] or len(data) % 188:
                raise ValueError(f"Invalid delivered TS: {name}")
            subprocess.run([str(decoder), "-nostdin", "-hide_banner", "-v", "error",
                            "-f", "mpegts", "-i", "pipe:0", "-map", "0:v:0", "-f", "null", "-"],
                           input=data, timeout=15, check=True)
            decoded += 1
        expected = [[path, "127.0.0.1", 200] for path in
                    ["/one.m3u8", "/two.m3u8", "/derived.m3u8", *("/" + name for name in NAMES)]]
        if missing_third_segment:
            expected = expected[:-1]
            expected[-1][2] = 404
            if decoded != 2 or stop != "segment_transfer":
                raise ValueError("Injected segment failure not observed")
        if requests != expected:
            raise ValueError(f"Incomplete loopback transcript: {requests}")
        report = {
            "source_sha256": sha256(SOURCE.read_bytes()).hexdigest(),
            "window_source_sha256": sha256(WINDOW_SOURCE.read_bytes()).hexdigest(),
            "requests": requests, "segment_sha256": original,
            "playlist_sha256": sha256(emitted.encode()).hexdigest(),
            "decoder": re.match(r"ffmpeg version ([^\s]+)", subprocess.check_output(
                [str(decoder), "-version"], text=True)).group(1),
            "decoded_segments": decoded, "brs_assertions": len(labels),
            "scope": "Python loopback plus productive BRS assembly; not native transport or playback",
        }
        if stop:
            report["stop"] = stop
            report["injected_http_status"] = 404
        return report
    finally:
        handler.shutdown()
        handler.server_close()
        worker.join(3)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--brs", required=True, type=Path)
    cli.add_argument("--ffmpeg", required=True, type=Path)
    cli.add_argument("--missing-third-segment", action="store_true")
    args = cli.parse_args()
    print(json.dumps(run(args.brs.resolve(strict=True), args.ffmpeg.resolve(strict=True),
                         missing_third_segment=args.missing_third_segment), indent=2))


if __name__ == "__main__":
    main()
