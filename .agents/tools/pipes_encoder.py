"""Ejecuta DetectEncoder aislado con un hijo sintético de duración acotada."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

from loopback import SOURCE, ROOT

BASE = "497e95b4f834b026110015219031afe35a325976"
CHILD = """#!/usr/bin/env python3
import os, sys, time
from pathlib import Path
with open("calls", "a") as log:
    print(os.getpid(), file=log)
if os.environ["MODE"] == "slow":
    for _ in range(400):
        if Path("done").exists():
            sys.exit(1)
        time.sleep(.05)
if os.environ["MODE"] == "verbose":
    sys.stderr.write("x"*1048576)
sys.exit(0 if "h264_nvenc" in sys.argv else 1)
"""


def test(baseline):
    historical = subprocess.check_output(["git", "show", BASE + ":" + SOURCE.relative_to(ROOT).as_posix()],
                                         cwd=ROOT, text=True)
    module = SOURCE.with_name("BridgeEncoderProbe.cs")
    source = historical if baseline else (module if module.is_file() else SOURCE).read_text()
    end = source.find("private void SetStreamLabel(")
    if end < 0:
        end = source.rindex("\n    }")
    access = "internal" if not baseline and module.is_file() else "private"
    method = source[source.index(access + " static string DetectEncoder("):end]
    code = ("using System; using System.Diagnostics; class Test { " + method +
            "static void Main(string[] args){Console.WriteLine(DetectEncoder(args[0]));} }")
    sdk = Path(shutil.which("dotnet")).resolve()
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sdk.parent / "packs/Microsoft.NETCore.App.Ref"
    failures = 0
    print(BASE if baseline else "actual", flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        (folder / "Encoder.cs").write_text(code)
        (folder / "Encoder.runtimeconfig.json").write_text(
            '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
        subprocess.run([sdk, compiler, "-nologo", "-out:Encoder.dll",
                        *("-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")), "Encoder.cs"],
                       cwd=tmp, check=True, timeout=30)
        child = folder / "mock"
        child.write_text(CHILD)
        child.chmod(0o700)
        for mode in ("slow", "normal", "verbose"):
            work = folder / mode
            work.mkdir()
            try:
                with (work / "out").open("w") as out:
                    subprocess.run([sdk, folder / "Encoder.dll", child], cwd=work,
                                   env=dict(os.environ, MODE=mode), stdout=out,
                                   check=True, timeout=18)
                choice = (work / "out").read_text().strip()
                calls = (work / "calls").read_text().splitlines()
                active = 0
                for pid in calls:
                    try:
                        active += str(child).encode() in Path("/proc", pid, "cmdline").read_bytes().split(b"\x00")
                    except FileNotFoundError:
                        pass
                print(mode, choice, "intentos", len(calls), "hijos activos", active, flush=True)
                expected = ("libx264", 3, 0) if mode == "slow" else ("h264_nvenc", 2, 0)
                failures += (choice, len(calls), active) != expected
            finally:
                (work / "done").touch()
                time.sleep(.2)
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(test("--baseline" in sys.argv))
