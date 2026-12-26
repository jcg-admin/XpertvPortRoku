"""Ejercita subtítulos sintéticos por HTTP local y render por posición."""
import argparse
import hashlib
from http.client import HTTPConnection
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import re
import subprocess
import tempfile
from threading import Thread

APP_ROOTS = ("XuperTV Roku vmanguangua fixed/", "xupertv-roku/")
SOURCES = {
    ("components/Tasks/subtitle_task.brs", "components/Tasks/8f036.brs"): ("ParseSrt", "ParseBlock", "HmsToSec"),
    ("components/5ac93.brs",): ("RenderSubAt",),
}
SUBTITLES = b"1\n00:00:01,000 --> 00:00:03,000\nALFA\n\n2\n00:00:06,000 --> 00:00:08,000\nBETA\n"


class FixtureHandler(BaseHTTPRequestHandler):
    """Sirve exclusivamente el recurso sintético fijo en loopback."""

    def do_GET(self):
        if self.path != "/synthetic.srt":
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/x-subrip")
        self.send_header("Content-Length", str(len(SUBTITLES)))
        self.end_headers()
        self.wfile.write(SUBTITLES)

    def log_message(self, *_):
        pass


def download_fixture():
    """Obtiene los bytes realmente entregados por el servidor HTTP local."""
    with ThreadingHTTPServer(("127.0.0.1", 0), FixtureHandler) as server:
        worker = Thread(target=server.serve_forever, daemon=True)
        worker.start()
        connection = HTTPConnection("127.0.0.1", server.server_port, timeout=5)
        try:
            connection.request("GET", "/synthetic.srt")
            response = connection.getresponse()
            body = response.read()
            if response.status != 200 or body != SUBTITLES:
                raise ValueError(f"Unexpected HTTP result: {response.status}")
            return body
        finally:
            connection.close()
            server.shutdown()
            worker.join(timeout=5)


def program(repo, revision, body):
    """Conserva las rutinas productivas y sustituye sólo los nodos visuales."""
    blocks = []
    for candidates, names in SOURCES.items():
        files = subprocess.check_output(
            ["git", "-C", str(repo), "ls-tree", "-r", "--name-only", "-z", revision,
             "--", *(app + path for app in APP_ROOTS for path in candidates)]
        ).decode().split("\0")
        selected = [path for path in files if path]
        if len(selected) != 1:
            raise ValueError(f"Missing or ambiguous source: {candidates[0]}")
        source = subprocess.check_output(
            ["git", "-C", str(repo), "show", f"{revision}:{selected[0]}"]
        )
        for name in names:
            expression = rb"^(sub|function) " + name.encode() + rb"\(.*?^end \1\b"
            (match,) = re.finditer(expression, source, re.M | re.S)
            blocks.append(match[0].decode("utf-8"))
    srt = " + Chr(10) + ".join(json.dumps(line) for line in body.decode().splitlines())
    return "\n".join(blocks) + f"""
sub Main()
    m.subCues = ParseSrt({srt})
    print "CUES:" + m.subCues.Count().ToStr()
    m.subLabel = {{text: ""}}
    m.subShadow = {{text: ""}}
    m.subCueIdx = 0
    m.subLangIdx = 0
    m.subOffset = 0
    for each pos in [0, 2, 5, 7, 2, 9]
        RenderSubAt(pos)
        print pos.ToStr() + ":" + m.subLabel.text + ":" + m.subShadow.text
    end for
end sub
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--brs", required=True, type=Path)
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--revision", default="HEAD")
    args = parser.parse_args()
    brs = args.brs.resolve(strict=True)
    assert subprocess.check_output([str(brs), "--version"], text=True).strip() == "0.45.0"
    rev = subprocess.check_output(
        ["git", "-C", str(args.repo), "rev-parse", "--verify", args.revision + "^{commit}"], text=True
    ).strip()
    body = download_fixture()
    with tempfile.TemporaryDirectory(prefix="xpr-subtitle-") as folder:
        fixture = Path(folder) / "probe.brs"
        fixture.write_text(program(args.repo, rev, body), encoding="utf-8")
        result = subprocess.run([str(brs), "-r", folder, str(fixture)], capture_output=True,
                                text=True, timeout=20, check=False)
    expected = ["CUES:2", "0::", "2:ALFA:ALFA", "5::", "7:BETA:BETA", "2:ALFA:ALFA", "9::"]
    if result.returncode or result.stderr or result.stdout.splitlines() != expected:
        raise SystemExit(f"Unexpected subtitle result: {result.returncode}\n{result.stdout}{result.stderr}")
    print(f"HTTP 200; {len(body)} bytes; SHA-256 {hashlib.sha256(body).hexdigest()}; revision {rev}")
    print(result.stdout, end="")


if __name__ == "__main__":
    main()
