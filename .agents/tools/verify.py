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

ROOT = Path(__file__).resolve().parents[2]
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


def verify(dest, evolution_sha256=None):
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
            run(mode, [py, ".agents/tools/packages.py", mode] + ([] if mode == "auxiliary" else [archive]),
                files=(archive,) if mode == "compare" else ())
        brs = ROOT.parent / ".xpr/node_modules/.bin/brs"
        for script in ("quality", "bridge", "windows_hls", "catalog", "ota", "subtitles", "probe", "audio"):
            interpreter = (shutil.which("brs") or brs) if script in ("quality", "catalog", "ota") else brs
            extra = ("ffmpeg", "ffprobe") if script == "audio" else ()
            run("regression" if script == "quality" else script, [py, f".agents/tools/{script}.py"],
                tools=("git", "node", interpreter, *extra))

        runtime = shutil.which("dotnet")
        compiler = (Path(runtime).resolve().parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
                    if runtime else None)
        for mode, flags in [("installer", []), ("installer_versions", ["--versions"])]:
            run(mode, [py, ".agents/tools/installer.py", *flags], tools=("dotnet",),
                files=(compiler,) if compiler else ())
        run("loopback", [py, ".agents/tools/loopback.py"], tools=("dotnet", "ffmpeg"),
            files=(compiler,) if compiler else ())
        run("deadline", [py, ".agents/tools/deadline.py"], tools=("dotnet",),
            files=(compiler,) if compiler else ())
        package = Path(os.environ.get("XPR_NET48", "/tmp/xpr-net48.nupkg"))
        run("crossbuild", [py, "-B", ".agents/tools/crossbuild.py"], tools=("dotnet",),
            modules=("dnfile",), files=(package, compiler) if compiler else (package,))
        for script in ("languages", "lab", "restart", "reach", "managed", "provenance",
                       "partial_read", "selection_order", "device_order", "epochs", "selector",
                       "session_race", "session_stop", "player_integration", "duration", "ts_proxy", "home_contracts"):
            run(script, [py, "-B", f".agents/tools/{script}.py"])
        if evolution_sha256:
            run("workspace", [py, "-B", ".agents/tools/workspace.py",
                "--baseline", "HEAD", "--evolution-sha256", evolution_sha256],
                tools=("git",))
        else:
            (dest / "workspace.log").write_text("Falta SHA-256 adjudicado independientemente\n")
            codes["workspace"] = None
            outcomes["workspace"] = "blocked"
        run("workspace_tests", [py, "-B", "-m", "unittest", "discover", "-s",
            ".agents/tools/tests", "-p", "test_workspace.py"])
        run("recovery", [py, "-B", ".agents/tools/recovery.py", "--check"], tools=("git",))
        run("context", [py, "-B", ".agents/tools/check_context.py"], modules=("dnfile", "dncil"))
        run("groups", [py, "-B", ".agents/tools/groups.py"], tools=("dotnet", "ffmpeg", "ffprobe"))
        run("encoder", [py, "-B", ".agents/tools/pipes_encoder.py"], tools=("dotnet",))
        run("isolation", [py, "-B", "build/isolation.py"], tools=("git", "dotnet"), modules=("dnfile",))
        run("inventory", [py, ".agents/tools/structure.py", "--check", "--metrics"])
        run("transports", [py, ".agents/tools/transports.py", "--check"])
        run("desktop_check", [py, ".agents/tools/desktop_check.py"], tools=("git",), modules=("dnfile", "pefile"))
        run("assembly", [py, ".agents/tools/assembly.py"], tools=("git",), modules=("dnfile", "pefile", "dncil"))
        run("git_gate", [py, "-B", "-m", "unittest", "discover", "-s",
            ".agents/tools/tests", "-p", "test_git_gate.py"])
        run("publication", [py, "-B", "-m", "unittest", "discover", "-s",
            ".agents/tools/tests", "-p", "test_publication.py"])
        run("docs", [TOOLS / "venv/bin/sphinx-build", "-W", "-n", "-E", "-b", "html",
                     "doc", Path(tmp, "html")])
    (dest / "status.json").write_text(json.dumps(codes, indent=2) + "\n")
    (dest / "outcomes.json").write_text(json.dumps(outcomes, indent=2) + "\n")
    return int(any(value != 0 for value in codes.values()))


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dest", nargs="?", type=Path)
    parser.add_argument("--check", choices=("xml", "structure", "resources"))
    parser.add_argument("--evolution-sha256")
    args = parser.parse_args()
    if args.check:
        inspect(args.check)
    elif args.dest is not None:
        sys.exit(verify(args.dest, args.evolution_sha256))
    else:
        parser.error("Indica el destino o un control estático")
