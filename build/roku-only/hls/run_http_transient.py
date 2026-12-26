"""Servidor y cliente HTTP de prueba para fallas deterministas en loopback."""
from collections import Counter
from contextlib import contextmanager
from http.client import HTTPConnection, IncompleteRead
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock, Thread
import time
import argparse
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

PLAYLIST = b"#EXTM3U\n#EXT-X-TARGETDURATION:1\n#EXTINF:1.0,\nseg00.ts\n#EXT-X-ENDLIST\n"
PLAN = {
    "/lag": ("lag", "ok"),
    "/timeout": ("timeout", "ok"),
    "/interrupted": ("interrupted", "ok"),
    "/unavailable": ("unavailable", "ok"),
    "/request-timeout": ("request_timeout", "ok"),
    "/exhausted": ("unavailable",),
    "/blocked": ("blocked",),
}
CLIENT_TIMEOUT = 0.25


@contextmanager
def transient_origin():
    counts = Counter()
    lock = Lock()

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def do_GET(self):
            modes = PLAN.get(self.path)
            if modes is None:
                self.send_error(404)
                return
            with lock:
                index = counts[self.path]
                counts[self.path] += 1
            mode = modes[min(index, len(modes) - 1)]
            if mode == "lag":
                time.sleep(0.03)
            if mode == "timeout":
                time.sleep(0.6)
            status = {"unavailable": 503, "request_timeout": 408, "blocked": 403}.get(mode, 200)
            payload = PLAYLIST if status == 200 else b""
            self.send_response(status)
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            try:
                self.wfile.write(payload[:len(payload)//2] if mode == "interrupted" else payload)
            except (BrokenPipeError, ConnectionResetError):
                pass

    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            yield server.server_port, counts
        finally:
            server.shutdown()
            thread.join(1)


def fetch_once(port, path):
    """No decide ni repite: sólo clasifica el resultado de una solicitud."""
    status = 0
    conn = HTTPConnection("127.0.0.1", port, timeout=CLIENT_TIMEOUT)
    try:
        conn.request("GET", path)
        result = conn.getresponse()
        status = result.status
        payload = result.read()
        return status, "finished", payload
    except TimeoutError:
        return status, "timeout", b""
    except (IncompleteRead, ConnectionError):
        return status, "interrupted", b""
    finally:
        conn.close()



def policy(source, brs, status, state, attempts, idempotent):
    """Delega clasificación y recomendación al código BrightScript productivo."""
    routines = []
    for name in (b"DiagnosticsHttpOutcome", b"DiagnosticsCanRetry"):
        pattern = rb"(?im)^function " + name + rb"\([^\n]*\)[\s\S]*?^end function\r?\n"
        code, = re.findall(pattern, source + b"\n")
        routines.append(code)
    with TemporaryDirectory(prefix="xpr-http-policy-") as temp:
        root = Path(temp)
        (root / "manifest").write_text("title=Offline HTTP policy\nmajor_version=1\n")
        program = root / "policy.brs"
        fixture = f"""
sub Main()
    result = DiagnosticsHttpOutcome({status}, "{state}")
    retry = DiagnosticsCanRetry(result, {attempts}, {str(idempotent).lower()})
    print FormatJson({{outcome:result, retry:retry}})
end sub
"""
        program.write_bytes(b"\n".join(routines) + fixture.encode("ascii"))
        out = subprocess.run([str(brs), "-r", temp, str(program)], timeout=10,
                             capture_output=True, text=True, check=True)
    if out.stderr:
        raise ValueError("Unexpected interpreter diagnostics")
    return json.loads(out.stdout)


def run(checkout, brs):
    source = (checkout / "build/roku-only/diagnostics/runtime/source/diagnostics.brs").read_bytes()
    observations = []
    with transient_origin() as (port, counts):
        for path, expected in (
            ("/lag", "ok"), ("/timeout", "timeout"), ("/interrupted", "transport_error"),
            ("/unavailable", "unavailable"), ("/request-timeout", "timeout"),
            ("/exhausted", "unavailable"), ("/blocked", "unauthorized"),
        ):
            status, state, payload = fetch_once(port, path)
            first = policy(source, brs, status, state, 1, True)
            assert first == {"outcome": expected, "retry": expected in {"timeout", "unavailable", "transport_error"}}, first
            tail = {"outcome": first["outcome"], "retry": first["retry"]}
            if first["retry"]:
                assert not policy(source, brs, status, state, 1, False)["retry"]
                status, state, payload = fetch_once(port, path)
                tail = policy(source, brs, status, state, 2, True)
                assert tail == {"outcome": "unavailable" if path == "/exhausted" else "ok",
                                "retry": False}, tail
            assert counts[path] == (2 if first["retry"] else 1)
            assert payload == (PLAYLIST if tail["outcome"] == "ok" else b"")
            observations.append({"path": path, "first": first, "last": tail, "requests": counts[path]})
    return {"cases": observations, "hardware": "NOT_RUN", "policy_applied_by": "offline_harness"}


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without Python optimization to preserve test assertions")
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--checkout", type=lambda path: Path(path).resolve(), required=True)
    cli.add_argument("--brs", type=lambda path: Path(path).resolve(), required=True)
    args = cli.parse_args()
    print(json.dumps(run(args.checkout, args.brs), indent=2))
