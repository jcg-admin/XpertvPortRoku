"""Ejercita respuestas HTTP de un Portal ficticio y callbacks productivos."""
import argparse
from hashlib import sha256
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import sys
import re
import subprocess
from tempfile import TemporaryDirectory
from threading import Thread
from urllib.error import HTTPError
from urllib.request import ProxyHandler, build_opener

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".agents/tools/roku"))
from source_locator import current

HERE = Path(__file__).resolve().parent
APP = HERE.parents[1] / "xupertv-roku"
GOOD = b'{"returnCode":"0","data":{"childColumnList":[{"title":"new"}]}}'
FIXTURES = {"reject": (403, GOOD), "malformed": (200, b'{"returnCode":'), "valid": (200, GOOD)}
SYMBOLS = {"source/a7f19.brs": ["Api_ParseOp", "Api_LicenseGone"],
           "components/17c82.brs": ["LiveCategoryArray", "OnCategoriesResp", "OnCategoriesError"]}


def compose():
    """Extrae las funciones de parseo y recepción sin modificar sus cuerpos."""
    code = []
    for path, symbols in SYMBOLS.items():
        data = current(APP, path).read_bytes()
        for symbol in symbols:
            expr = rb"^(function|sub) " + symbol.encode() + rb"\(.*?^end \1\r?(?:\n|$)"
            matches = list(re.finditer(expr, data, re.M | re.S))
            if len(matches) != 1:
                raise ValueError(f"Missing or ambiguous production routine: {symbol}")
            code.append(matches[0][0])
    code.append((HERE / "fixtures/portal-loopback/scenarios.brs").read_bytes())
    return b"\n".join(code)


def run(brs):
    """El adaptador local obtiene HTTP real; XuperTask nativo no se ejecuta."""
    requests = []

    class FixtureHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            name = self.path.removeprefix("/columns/")
            if name not in FIXTURES or self.path != "/columns/" + name:
                self.send_error(404)
                return
            status, body = FIXTURES[name]
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            requests.append({"ip": self.client_address[0], "path": self.path,
                             "status": status, "sha256": sha256(body).hexdigest()})

        def log_message(self, format, *args):
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), FixtureHandler)
    worker = Thread(target=server.serve_forever, daemon=True)
    worker.start()
    try:
        client = build_opener(ProxyHandler({}))
        origin = f"http://127.0.0.1:{server.server_address[1]}"
        with TemporaryDirectory(prefix="xpr-portal-loopback-") as work:
            work = Path(work)
            (work / "manifest").write_text("title=XPR Portal loopback\nmajor_version=1\nminor_version=0\nbuild_version=0\n")
            for name, expected in FIXTURES.items():
                url = origin + "/columns/" + name
                try:
                    response = client.open(url, timeout=5)
                except HTTPError as error:
                    response = error
                with response:
                    observed = response.code, response.read()
                    if observed != expected or response.geturl() != url:
                        raise ValueError(f"Unexpected loopback response: {name}")
                (work / (name + ".status")).write_text(str(observed[0]))
                (work / (name + ".json")).write_bytes(observed[1])
            fixture = work / "program.brs"
            fixture.write_bytes(compose())
            run_result = subprocess.run([str(brs), "-r", str(work), str(HERE / "check_value.brs"),
                                        str(fixture)], text=True, capture_output=True, timeout=20, check=False)
        lines = run_result.stdout.splitlines()
        cases = [json.loads(line[5:]) for line in lines if line.startswith("PASS ")]
        expected_diagnostic = "BRIGHTSCRIPT: ERROR: ParseJSON: Unexpected end of JSON input"
        if (run_result.returncode or run_result.stderr.strip() != expected_diagnostic or len(cases) != 10
                or len({case["label"] for case in cases}) != 10
                or any(case["actual"] != case["expected"] for case in cases)
                or lines.count("FAILURES= 0") != 1 or any(line.startswith("FAIL ") for line in lines)):
            raise ValueError(f"Incomplete Portal fixture results: {run_result.stdout}\n{run_result.stderr}")
        if len(requests) != 3 or requests[0]["sha256"] != requests[2]["sha256"]:
            raise ValueError("403 and 200 must use the same successful-shaped body")
        return {
            "sources_sha256": {p: sha256(current(APP, p).read_bytes()).hexdigest() for p in SYMBOLS},
            "requests": requests, "cases": cases, "pass_count": len(cases), "fail_count": 0,
            "expected_malformed_diagnostic": expected_diagnostic,
            "scope": "HTTP loopback with adapter; productive parsing and callback identity; no Portal renewal or physical UI",
        }
    finally:
        server.shutdown()
        server.server_close()
        worker.join(3)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--brs", required=True, type=Path)
    args = cli.parse_args()
    brs = args.brs.resolve(strict=True)
    if subprocess.check_output([str(brs), "--version"], text=True).strip() != "0.45.0":
        raise SystemExit("Expected brs 0.45.0")
    print(json.dumps(run(brs), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
