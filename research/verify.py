"""Ejecuta verificaciones independientes y registra códigos sin ocultar diferencias."""
import importlib.util
import json
import os
import re
import shutil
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

    outcomes = {}

    def run(name, args, cwd=ROOT, tools=(), modules=(), files=()):
        missing = [str(t) for t in (args[0], *tools) if not shutil.which(str(t))]
        missing.extend(m for m in modules if not importlib.util.find_spec(m))
        missing.extend(str(f) for f in files if not f.is_file())
        with (dest / (name + ".log")).open("w") as log:
            if missing:
                print("Faltan requisitos:", ", ".join(missing), file=log)
                outcomes[name] = "blocked"
                codes[name] = None
                print(name, "blocked", *missing)
                return
            try:
                codes[name] = subprocess.run(args, cwd=cwd, stdout=log, stderr=subprocess.STDOUT,
                                             timeout=120).returncode
                outcomes[name] = "passed" if codes[name] == 0 else "failed"
                if name == "compare" and codes[name] == 1:
                    log.flush()
                    try:
                        report = json.loads(Path(log.name).read_text())
                        if report["references"]["XuperTV-vManguangua-fixed.zip"]["differences"]:
                            outcomes[name] = "different"
                    except (ValueError, KeyError, TypeError):
                        pass
            except (OSError, subprocess.TimeoutExpired) as exc:
                outcomes[name] = "error"
                print(exc, file=log)
                codes[name] = None
        print(name, outcomes[name], codes[name])

    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp, "candidate.zip")
        py = sys.executable
        run("static", [TOOLS / "node_modules/.bin/bsc", "--createPackage", "false",
                       "--copyToStaging", "false"], APP, tools=("node",))
        for mode in ("xml", "structure", "resources"):
            run(mode, [py, __file__, "--check", mode], tools=("ffmpeg",) if mode == "resources" else ())
        for mode in ("build", "compare", "auxiliary"):
            run(mode, [py, "research/packages.py", mode] + ([] if mode == "auxiliary" else [archive]),
                files=(archive,) if mode == "compare" else ())
        brs = ROOT.parent / ".xpr/node_modules/.bin/brs"
        for script in ("quality", "bridge", "windows_hls", "catalog", "ota", "subtitles", "probe", "audio"):
            interpreter = (shutil.which("brs") or brs) if script in ("quality", "catalog", "ota") else brs
            extra = ("ffmpeg", "ffprobe") if script == "audio" else ()
            run("regression" if script == "quality" else script, [py, f"research/{script}.py"],
                tools=("git", "node", interpreter, *extra))

        runtime = shutil.which("dotnet")
        compiler = (Path(runtime).resolve().parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
                    if runtime else None)
        for mode, flags in [("installer", []), ("installer_versions", ["--versions"])]:
            run(mode, [py, "research/installer.py", *flags], tools=("dotnet",),
                files=(compiler,) if compiler else ())
        run("loopback", [py, "research/loopback.py"], tools=("dotnet", "ffmpeg"),
            files=(compiler,) if compiler else ())
        run("deadline", [py, "research/deadline.py"], tools=("dotnet",),
            files=(compiler,) if compiler else ())
        package = Path(os.environ.get("XPR_NET48", "/tmp/xpr-net48.nupkg"))
        run("crossbuild", [py, "-B", "research/crossbuild.py"], tools=("dotnet",),
            modules=("dnfile",), files=(package, compiler) if compiler else (package,))
        for script in ("languages", "lab", "restart", "reach", "managed", "provenance",
                       "partial_read", "selection_order", "device_order", "epochs", "selector",
                       "session_race", "session_stop", "player_integration", "duration", "ts_proxy", "home_contracts"):
            run(script, [py, "-B", f"research/{script}.py"])
        run("workspace", [py, "-B", "research/workspace.py", "--baseline", "HEAD"], tools=("git",))
        run("workspace_tests", [py, "-B", "-m", "unittest", "research/test_workspace.py"])
        run("recovery", [py, "-B", "research/recovery.py", "--check"], tools=("git",))
        run("context", [py, "-B", "research/check_context.py"], modules=("dnfile", "dncil"))
        run("groups", [py, "-B", "research/groups.py"], tools=("dotnet", "ffmpeg", "ffprobe"))
        run("encoder", [py, "-B", "research/pipes_encoder.py"], tools=("dotnet",))
        run("isolation", [py, "-B", "build/isolation.py"], tools=("git", "dotnet"), modules=("dnfile",))
        run("inventory", [py, "research/structure.py", "--check", "--metrics"])
        run("transports", [py, "research/transports.py", "--check"])
        run("desktop_check", [py, "research/desktop_check.py"], tools=("git",), modules=("dnfile", "pefile"))
        run("assembly", [py, "research/assembly.py"], tools=("git",), modules=("dnfile", "pefile", "dncil"))
        run("git_gate", [py, "-B", "-m", "unittest", "research/test_git_gate.py", "research/test_publication.py"])
        run("docs", [TOOLS / "venv/bin/sphinx-build", "-W", "-n", "-E", "-b", "html",
                     "doc", Path(tmp, "html")])
    (dest / "status.json").write_text(json.dumps(codes, indent=2) + "\n")
    (dest / "outcomes.json").write_text(json.dumps(outcomes, indent=2) + "\n")
    return int(any(value != 0 for value in codes.values()))


if __name__ == "__main__":
    if sys.argv[1] == "--check":
        inspect(sys.argv[2])
    else:
        sys.exit(verify(Path(sys.argv[1])))
