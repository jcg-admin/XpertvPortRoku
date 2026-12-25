"""WS03, WS04, WS14 y WS15. Índice de operaciones sin destinos ni cargas."""
import re
from pathlib import Path

APP = Path(__file__).resolve().parents[2] / "XuperTV Roku vmanguangua fixed"
BRS = re.compile(r"^\s*(?:sub|function)\s+(\w+)\s*\(", re.I)
CS = re.compile(r"^\s*(?:public|private|protected|internal)\s+(?:(?:static|override|async)\s+)*(?:[\w<>\[\],]+\s+)?(\w+)\s*\(")
CREATE = re.compile(r'CreateObject\("((?:roUrlTransfer|roStreamSocket|roSocketAddress|roMessagePort))"\s*\)|'
                    r'CreateObject\("roSGNode",\s*"([\w]+Task|ManifestProxy|Video|Timer)"\)', re.I)
CONTROL = re.compile(r'\b([\w.]+)\.control\s*=\s*"(start|play|stop|run|resume|pause)"', re.I)
TIMING = re.compile(r'\b(wait|Sleep|WaitOne|WaitForExit|SetMinimumTransferRate)\(\s*(\w+)(?:,\s*(\d+))?|'
                    r'\b(Timeout|ReceiveTimeout|SendTimeout|duration|timeoutMs)\s*=\s*(\d+(?:\.\d+)?)', re.I)
ACTIONS = {
    "crear": "TcpListener UdpClient TcpClient Thread Process StreamReader FileStream",
    "cliente": "NewHttpReq AsyncGetToString AsyncGetToFile AsyncPostFromString GetToFile GetToString "
               "BeginConnect EndConnect GetResponse GetRequestStream GetResponseStream GetStream",
    "escucha": "Listen Accept AcceptTcpClient NotifyReadable",
    "flujo": "Send Receive QueueUserWorkItem Start",
    "cerrar": "Stop AsyncCancel Kill Dispose Close DeleteFile KillActiveStream StopServer ShutdownAll",
    "retirar": "Delete",
    "confianza": "SetCertificatesFile InitClientCertificates",
}
PATTERNS = [(kind, re.compile((r"\bnew\s+" if kind == "crear" else r"\b") +
                              "(" + "|".join(items.split()) + r")\s*\(", re.I))
            for kind, items in ACTIONS.items()]


def classify(line):
    for match in CREATE.finditer(line):
        yield "crear", match[1] or match[2]
    for match in CONTROL.finditer(line):
        yield "control", match[1] + "." + match[2].upper()
    # No interpretar nombres ni llamadas incluidos en texto de la interfaz.
    code = re.sub(r'"(?:\\.|""|[^"\\])*"', '""', line)
    code = re.split(r"//|'", code)[0]
    for match in TIMING.finditer(code):
        yield "tiempo", "=".join(x for x in match.groups() if x)
    for kind, pattern in PATTERNS:
        for match in pattern.finditer(code):
            yield kind, match[1]
    if "WebRequest.Create(" in code:
        yield "crear", "WebRequest"
    if re.search(r"\busing\s*\(", code):
        yield "alcance", "using"


def inventory():
    for path in sorted(APP.rglob("*")):
        if path.suffix not in (".brs", ".cs"):
            continue
        function = "global"
        for number, line in enumerate(path.read_text(encoding="utf-8-sig").splitlines(), 1):
            if line.lstrip().startswith(("'", "//")):
                continue
            declaration = (BRS if path.suffix == ".brs" else CS).match(line)
            if declaration:
                function = declaration[1]
                continue
            for kind, action in classify(line):
                yield path.relative_to(APP), function, number, kind, action


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--snapshot", type=Path,
                        help="Captura alternativa; requiere --check")
    args = parser.parse_args()
    if args.snapshot is not None and not args.check:
        parser.error("--snapshot requires --check")
    rows = list(inventory())
    table = "archivo\tfunción\tlínea\tclase\toperación\n" + "".join(
        "\t".join(map(str, row)) + "\n" for row in rows)
    if args.check:
        snapshot = args.snapshot or Path(__file__).resolve().parents[2] / "research/runs/transports.tsv"
        if table != snapshot.read_text(encoding="utf-8"):
            raise ValueError("Catálogo de transportes desactualizado")
        print(len(rows), "operaciones en", len({r[:2] for r in rows}), "funciones de",
              len({r[0] for r in rows}), "archivos")
    else:
        print(table, end="")
    required = {"TcpListener", "UdpClient", "TcpClient", "WebRequest", "roUrlTransfer",
                "roStreamSocket", "AsyncCancel", "DeleteFile", "KillActiveStream"}
    missing = required.difference(row[-1] for row in rows)
    if missing:
        raise ValueError(sorted(missing))
