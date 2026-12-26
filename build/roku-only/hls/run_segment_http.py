"""Contrasta las referencias Live con dos oyentes HTTP sólo en loopback."""

import argparse
from contextlib import ExitStack, contextmanager
from hashlib import sha256
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from threading import Thread
from urllib.error import HTTPError
from urllib.parse import urljoin
from urllib.request import ProxyHandler, build_opener

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from check_future_overlays import (
    BASE_RECEIPT, PROOF, SEGMENT_ORIGIN, WINDOW_READINESS, apply_checked,
    blob, hashes, stage_base,
)
from run_candidate_probes import ROKU, routines

SEGMENT = "seg00.ts"
TARGET = f"/feed/{SEGMENT}?segment=one"
PLAYLIST = "/feed/index.m3u8?manifest=only"


@contextmanager
def server(bodies, requests):
    """Transporta sólo recursos sintéticos registrados."""
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            body = bodies.get(self.path)
            status = 200 if body is not None else 404
            requests.append((self.path, status))
            self.send_response(status)
            self.send_header("Content-Length", str(len(body or b"")))
            self.end_headers()
            self.wfile.write(body or b"")

        def log_message(self, format, *args):
            pass

    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as listener:
        worker = Thread(target=listener.serve_forever, daemon=True)
        worker.start()
        try:
            yield f"http://127.0.0.1:{listener.server_port}"
        finally:
            listener.shutdown()
            worker.join(3)


def emit(stage, sandbox, brs, upstream, body):
    proxy = (stage / "components/Tasks/68d2f.brs").read_bytes()
    parser = (stage / "source/b540f.brs").read_bytes()
    setup = routines((ROKU / "manifest_window.brs").read_bytes(), "reset_window")
    (sandbox / "manifest").write_text("title=Segment HTTP comparison\nmajor_version=1\n")
    (sandbox / "origin.txt").write_text(upstream)
    (sandbox / "playlist.m3u8").write_bytes(body)
    script = sandbox / "emit.brs"
    script.write_bytes(b"\n".join((proxy, parser, setup, b"""
sub Main()
    reset_window()
    IngestManifest(ReadAsciiFile("pkg:/playlist.m3u8"), ReadAsciiFile("pkg:/origin.txt"))
    output = AccumulateAndBuild()
    if m.servedN <> 1 then return
    print output
end sub
""")))
    result = subprocess.run([str(brs), "-r", str(sandbox), str(script)], text=True,
                            capture_output=True, check=True, timeout=20)
    if result.stderr or not result.stdout.startswith("#EXTM3U"):
        raise ValueError("No productive manifest was emitted")
    return result.stdout.encode()


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    brs = args.brs.resolve(strict=True)
    fixture = ROKU / "fixtures/hls-loopback"
    media = (fixture / SEGMENT).read_bytes()
    expected = dict(line.split()[::-1] for line in (fixture / "SHA256SUMS").read_text().splitlines())
    if sha256(media).hexdigest() != expected[SEGMENT]:
        raise ValueError("Synthetic segment identity mismatch")
    body = f"#EXTM3U\n#EXT-X-MEDIA-SEQUENCE:12\n#EXTINF:2,\n{SEGMENT}?segment=one\n".encode()
    proof = json.loads(blob(BASE_RECEIPT, PROOF))
    inventory = set(proof["files"])
    client = build_opener(ProxyHandler({}))
    upstream_requests, proxy_requests = [], []
    proxy_bodies = {}

    def fetch(uri):
        with client.open(uri, timeout=4) as response:
            if response.geturl() != uri or response.status != 200:
                raise ValueError("Unexpected loopback response")
            return response.read()

    with tempfile.TemporaryDirectory(prefix="xpr-segment-http-") as tmp, ExitStack() as stack:
        root = Path(tmp)
        stage, sandbox = root / "stage", root / "sandbox"
        stage.mkdir()
        sandbox.mkdir()
        stage_base(stage, inventory)
        if hashes(stage, inventory) != proof["files"]:
            raise ValueError("Unexpected base profile")
        apply_checked(stage, (HERE.parent / WINDOW_READINESS).read_bytes(), inventory)
        origin = stack.enter_context(server({PLAYLIST: body, TARGET: media}, upstream_requests))
        proxy = stack.enter_context(server(proxy_bodies, proxy_requests))
        upstream_url, downstream_url = origin + PLAYLIST, proxy + "/live.m3u8"
        statuses = {}
        for phase in ("old", "overlay"):
            if phase == "overlay":
                apply_checked(stage, (HERE.parent / SEGMENT_ORIGIN).read_bytes(), inventory)
            proxy_bodies["/live.m3u8"] = emit(stage, sandbox, brs, upstream_url, fetch(upstream_url))
            lines = [l for l in fetch(downstream_url).decode().splitlines() if l and not l.startswith("#")]
            reference, = lines
            endpoint = urljoin(downstream_url, reference)
            allowed_endpoint = proxy + f"/{SEGMENT}?segment=one" if phase == "old" else origin + TARGET
            if endpoint != allowed_endpoint:
                raise ValueError("Wrong endpoint or segment query")
            try:
                received = fetch(endpoint)
            except HTTPError as exc:
                if phase != "old" or exc.code != 404:
                    raise
                statuses[phase] = 404
            else:
                if phase != "overlay" or received != media:
                    raise ValueError("Unexpected segment bytes or phase")
                statuses[phase] = 200
        if upstream_requests != [(PLAYLIST, 200), (PLAYLIST, 200), (TARGET, 200)]:
            raise ValueError("Unexpected origin requests")
        if proxy_requests != [("/live.m3u8", 200), (f"/{SEGMENT}?segment=one", 404), ("/live.m3u8", 200)]:
            raise ValueError("Unexpected proxy requests")
    print(json.dumps({"status": statuses, "origin_requests": upstream_requests,
                      "proxy_requests": proxy_requests, "segment_sha256": expected[SEGMENT],
                      "scope": "BRS manifest production; Python HTTP adapter; no native playback"}, indent=2))


if __name__ == "__main__":
    main()
