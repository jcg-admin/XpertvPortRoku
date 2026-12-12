"""Ejecuta verificaciones independientes y registra códigos sin ocultar diferencias."""
import json
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "XuperTV Roku vmanguangua fixed"
TOOLS = ROOT.parent / ".roku-tools"


def inspect(mode):
    if mode == "xml":
        nodes = [ET.parse(p).getroot() for p in APP.rglob("*.xml")]
        if not nodes or any(n.tag != "component" for n in nodes):
            raise ValueError("Componentes XML")
        print(len(nodes), "componentes")
    elif mode == "structure":
        required = {"manifest", "source/main.brs", "components/MainScene.xml"}
        for p in APP.rglob("*.xml"):
            required.update(re.findall(r'uri="pkg:/([^"]+)"', p.read_text()))
        missing = sorted(p for p in required if not (APP / p).is_file())
        if missing:
            raise ValueError(missing)
        print(len(required), "rutas existentes")
    elif mode == "resources":
        refs = re.findall(r"pkg:/([^\s]+)", (APP / "manifest").read_text())
        if not refs or any(not (APP / p).stat().st_size for p in refs + ["rsc/4d91.dat"]):
            raise ValueError("Recursos vacíos")
        codecs = json.loads((APP / "rsc/vod_codecs.json").read_bytes())
        if not codecs["4"] or not codecs["6"] or set(codecs["4"]) & set(codecs["6"]):
            raise ValueError("Mapa de códecs")
        subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-i", APP / "rsc/intro.mp3",
                        "-f", "null", "-"], check=True)
        print(len(refs), "referencias, kit presente, mapa válido y MP3 decodificado")
    else:
        raise ValueError(mode)


def verify(dest):
    dest.mkdir(parents=True, exist_ok=False)
    codes = {}

    def run(name, args, cwd=ROOT):
        with (dest / (name + ".log")).open("w") as log:
            try:
                codes[name] = subprocess.run(args, cwd=cwd, stdout=log, stderr=subprocess.STDOUT,
                                             timeout=120).returncode
            except (OSError, subprocess.TimeoutExpired) as exc:
                print(exc, file=log)
                codes[name] = None
        print(name, codes[name])

    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp, "candidate.zip")
        py = sys.executable
        run("static", [TOOLS / "node_modules/.bin/bsc", "--createPackage", "false",
                       "--copyToStaging", "false"], APP)
        for mode in ("xml", "structure", "resources"):
            run(mode, [py, __file__, "--check", mode])
        for mode in ("build", "compare", "auxiliary"):
            run(mode, [py, "research/packages.py", mode] + ([] if mode == "auxiliary" else [archive]))
        run("regression", [py, "research/quality.py"])
        run("docs", [TOOLS / "venv/bin/sphinx-build", "-W", "-n", "-E", "-b", "html",
                     "doc", Path(tmp, "html")])
    (dest / "status.json").write_text(json.dumps(codes, indent=2) + "\n")
    return int(any(value != 0 for value in codes.values()))


if __name__ == "__main__":
    if sys.argv[1] == "--check":
        inspect(sys.argv[2])
    else:
        sys.exit(verify(Path(sys.argv[1])))
