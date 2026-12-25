"""Contrasta los bytes servidos y la reconstrucción TS en loopback."""

from hashlib import sha256
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer
import json
from pathlib import Path
import sys
from threading import Thread

LAB = Path(__file__).resolve().parent
sys.path.insert(0, str(LAB.parent / "native_lan"))
from serve_lan import Handler, load_assets  # noqa: E402


class QuietHandler(Handler):
    """Omite direcciones, rutas de acceso y marcas de tiempo innecesarias."""

    def log_message(self, *args):
        pass


def verify(assets):
    """Comprueba respuestas completas, rangos, límites y reconstrucción."""
    counts = {"200": 0, "206": 0, "416": 0}
    with ThreadingHTTPServer(("127.0.0.1", 0), QuietHandler) as server:
        server.client = "127.0.0.1"
        server.assets = assets
        worker = Thread(target=server.serve_forever, daemon=True)
        worker.start()

        def request(path, expected, range_value=None, method="GET"):
            conn = HTTPConnection("127.0.0.1", server.server_port, timeout=3)
            try:
                conn.request(method, path, headers={"Range": range_value} if range_value else {})
                response = conn.getresponse()
                body = response.read()
                assert response.status == expected
                assert int(response.getheader("Content-Length")) == expected_length
                counts[str(expected)] += 1
                return body, response.getheader("Content-Range")
            finally:
                conn.close()

        try:
            for path, (payload, _, digest) in sorted(assets.items()):
                size = len(payload)
                expected_length = size
                assert request(path, 200, method="HEAD") == (b"", None)
                body, content_range = request(path, 200)
                assert body == payload and content_range is None
                if not path.endswith(".ts"):
                    continue
                split = min(188 * 17, size - 1)
                expected_length = split
                first, header = request(path, 206, f"bytes=0-{split - 1}")
                assert header == f"bytes 0-{split - 1}/{size}"
                expected_length = size - split
                tail, header = request(path, 206, f"bytes={split}-")
                assert header == f"bytes {split}-{size - 1}/{size}"
                assert first + tail == payload and sha256(first + tail).hexdigest() == digest
                expected_length = 188
                assert request(path, 206, "bytes=-188") == (
                    payload[-188:], f"bytes {size - 188}-{size - 1}/{size}"
                )
                expected_length = 0
                assert request(path, 416, f"bytes={size}-") == (b"", f"bytes */{size}")
        finally:
            server.shutdown()
            worker.join(timeout=3)
    return counts


def main():
    original = load_assets()
    results = {"original": verify(original)}
    if len(sys.argv) == 2:
        folder = Path(sys.argv[1])
        paired = {}
        for path in sorted(folder.glob("*/*")):
            mime = "video/mp2t" if path.suffix == ".ts" else "application/vnd.apple.mpegurl"
            payload = path.read_bytes()
            paired["/media/" + path.relative_to(folder).as_posix()] = (
                payload, mime, sha256(payload).hexdigest()
            )
        if len(paired) != 10:
            raise ValueError("Incomplete matched HLS inventory")
        results["paired"] = verify(paired)
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()
