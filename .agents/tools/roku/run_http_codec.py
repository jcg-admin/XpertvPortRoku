"""Transfiere MPEG-TS real por HTTP y clasifica los bytes en BrightScript."""

import argparse
from contextlib import contextmanager
from hashlib import sha256
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import re
import subprocess
import tempfile
from threading import Thread
from urllib.error import HTTPError
from urllib.request import ProxyHandler, Request, build_opener

from source_locator import current_product

ROOT = Path(__file__).resolve().parents[3]
HERE = ROOT / "tests/roku"
SOURCE = current_product(ROOT, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs")
PREFIX_BYTES = 65536
SOURCES = {"avc.ts": ("h264", "libx264"), "hevc.ts": ("hevc", "libx265"),
           "audio.ts": (None, None)}
CASES = {"AVC MPEG-TS", "HEVC MPEG-TS", "AAC MPEG-TS has no video codec",
         "short transfer has no video codec"}


def generate(ffmpeg, ffprobe, root):
    """Genera patrones y AAC en silencio; verifica el contenedor y sus pistas."""
    media = {}
    for name, (codec, encoder) in SOURCES.items():
        path = root / name
        args = [ffmpeg, "-nostdin", "-v", "error", "-f", "lavfi",
                "-i", "anullsrc=r=48000:cl=stereo"]
        if encoder:
            args += ["-f", "lavfi", "-i", "testsrc2=size=160x96:rate=15",
                     "-map", "1:v", "-map", "0:a", "-c:v", encoder, "-g", "15",
                     "-preset", "ultrafast", "-threads:v", "1"]
            if encoder == "libx265":
                args += ["-x265-params", "pools=none:frame-threads=1:log-level=error"]
        subprocess.run([*args, "-t", "2", "-c:a", "aac", "-f", "mpegts", str(path)],
                       check=True, timeout=30)
        info = json.loads(subprocess.check_output([
            ffprobe, "-v", "error", "-show_entries", "stream=codec_name:format=format_name",
            "-of", "json", str(path),
        ], timeout=15))
        expected = [codec, "aac"] if codec else ["aac"]
        if info["format"]["format_name"] != "mpegts" or [
            stream["codec_name"] for stream in info["streams"]
        ] != expected:
            raise ValueError(f"Incorrect synthetic media profile: {name}")
        media[name] = path.read_bytes()
    return media


@contextmanager
def fixture_server(media):
    """Sirve un rango explícito o responde 404/416, sin acceder a archivos externos."""
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            name = self.path.removeprefix("/")
            if name not in media:
                self.send_error(HTTPStatus.NOT_FOUND)
                return
            data = media[name]
            match = re.fullmatch(r"bytes=(\d{1,8})-(\d{1,8})", self.headers.get("Range", ""))
            if not match:
                self.send_error(HTTPStatus.BAD_REQUEST)
                return
            start, end = map(int, match.groups())
            if start > end or start >= len(data):
                self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                self.send_header("Content-Range", f"bytes */{len(data)}")
                self.end_headers()
                return
            end = min(end, len(data) - 1)
            body = data[start:end + 1]
            self.send_response(HTTPStatus.PARTIAL_CONTENT)
            self.send_header("Content-Type", "video/mp2t")
            self.send_header("Content-Range", f"bytes {start}-{end}/{len(data)}")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, format, *args):
            pass

    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        worker = Thread(target=server.serve_forever, daemon=True)
        worker.start()
        try:
            yield f"http://127.0.0.1:{server.server_address[1]}"
        finally:
            server.shutdown()
            worker.join(5)


def transfer(origin, media, package):
    """Verifica semántica de Range y guarda únicamente los bytes recibidos."""
    client = build_opener(ProxyHandler({}))

    def request(name, end, start=0):
        return client.open(Request(f"{origin}/{name}",
                           headers={"Range": f"bytes={start}-{end}"}), timeout=5)

    evidence = []
    for name, output, count in [(key, key, PREFIX_BYTES) for key in media] + [
        ("avc.ts", "short.ts", 188),
    ]:
        with request(name, count - 1) as response:
            body = response.read()
            expected = media[name][:count]
            if (response.status != 206 or body != expected
                    or response.headers["Content-Range"]
                    != f"bytes 0-{len(expected) - 1}/{len(media[name])}"):
                raise ValueError(f"Incorrect HTTP transfer: {name}")
        # brs no implementa roByteArray.ReadFile; sólo se adapta la entrada.
        (package / (output + ".decimal")).write_text("".join(f"{byte:03d}" for byte in body), encoding="ascii")
        evidence.append({"fixture": output, "status": 206, "bytes": len(body),
                         "sha256": sha256(body).hexdigest()})
    for name, start, status in [("missing.ts", 0, 404), ("avc.ts", len(media["avc.ts"]), 416)]:
        try:
            with request(name, start + 15, start):
                raise ValueError(f"Negative control unexpectedly succeeded: {status}")
        except HTTPError as error:
            with error:
                if error.code != status:
                    raise
                if status == 416 and error.headers["Content-Range"] != f"bytes */{start}":
                    raise ValueError("Range error omitted representation length")
        evidence.append({"fixture": name, "status": status})
    return evidence


def run(brs, ffmpeg, ffprobe):
    """Ejecuta las funciones productivas exactas sobre los prefijos HTTP recibidos."""
    with tempfile.TemporaryDirectory(prefix="xpr-http-codec-") as directory:
        root = Path(directory)
        package = root / "package"
        package.mkdir()
        (package / "manifest").write_text("title=HTTP codec integration\nmajor_version=1\n")
        media = generate(ffmpeg, ffprobe, root)
        with fixture_server(media) as origin:
            evidence = transfer(origin, media, package)
        raw = SOURCE.read_bytes()
        functions = re.findall(
            rb"(?ms)^function ParseMpegTsCodec\([^\n]*\n.*?^end function\r?$", raw,
        )
        if len(functions) != 1:
            raise ValueError("Unexpected productive declarations")
        program = package / "probe.brs"
        program.write_bytes(b"\n".join([functions[0],
                            (HERE / "check_value.brs").read_bytes(),
                            (HERE / "fixtures/http-codec/scenarios.brs").read_bytes()]))
        result = subprocess.run([brs, "-r", str(package), str(program)], check=True,
                                capture_output=True, text=True, timeout=25)
        lines = result.stdout.splitlines()
        labels = [json.loads(line[5:])["label"] for line in lines if line.startswith("PASS ")]
        if result.stderr or len(labels) != len(CASES) or set(labels) != CASES or (
            [line for line in lines if line.startswith("FAIL")] != ["FAILURES= 0"]
        ):
            raise ValueError(f"Unexpected BRS report: {result.stdout}\n{result.stderr}")
    return {"scope": "local_http_integration_brs_codec_not_native_video",
            "source_sha256": sha256(raw).hexdigest(), "cases": labels, "http": evidence}


def main():
    """Orquesta la integración sin dispositivo, proveedor ni credenciales."""
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--brs", required=True)
    cli.add_argument("--ffmpeg", default="ffmpeg")
    cli.add_argument("--ffprobe", default="ffprobe")
    args = cli.parse_args()
    print(json.dumps(run(args.brs, args.ffmpeg, args.ffprobe), indent=2))


if __name__ == "__main__":
    main()
