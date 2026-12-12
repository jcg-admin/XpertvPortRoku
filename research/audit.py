"""Verificación local de XPR-INIT-01 sobre objetos de Git."""
import hashlib
import json
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

BASE = "8656d3bb872afe61fb414027eef11d229d849767"
ROOT = Path(__file__).resolve().parents[1]
APP = "XuperTV Roku vmanguangua fixed/"


def run(*args, cwd=ROOT):
    return subprocess.check_output(args, cwd=cwd)


def check(condition, label):
    if not condition:
        raise ValueError(label)


def audit(out):
    paths = run("git", "ls-tree", "-r", "--name-only", BASE).decode().splitlines()
    files = {p: run("git", "show", BASE + ":" + p) for p in paths}
    (out / "baseline.sha256").write_text("".join(
        f"{hashlib.sha256(b).hexdigest()}  {p}\n" for p, b in files.items()))
    print(BASE, len(paths), "archivos")
    app = {p[len(APP):]: b for p, b in files.items()
           if p.startswith(APP) and not p.startswith(APP + "installer/")}
    for path in paths:
        if path.endswith(".zip"):
            with ZipFile(BytesIO(files[path])) as z:
                check(z.testzip() is None, path)
                check(len(z.namelist()) == len(app) and set(z.namelist()) == set(app), path)
                diff = sorted(p for p in app if app[p] != z.read(p))
                build = re.search(rb"build_version=(\d+)", z.read("manifest"))[1].decode()
                print(path, "CRC OK", len(app), "build", build, "diferencias", diff)
                if "Manguangua" in path:
                    check(not diff, path)
    print("ZIP 49 en instalador, offset", files["XuperTV-Instalador.exe"].find(
        files["XuperTV-vManguangua-fixed.zip"]))
    for p in ("XuperTV-Puente-PC.exe", APP + "installer/XuperTvBridge.cs"):
        print(p, "ProbeAudioTracks", files[p].find(b"ProbeAudioTracks"))
    for p, data in sorted(app.items()):
        if p.endswith(".xml"):
            node = ET.fromstring(data)
            scripts = [s.attrib["uri"].removeprefix("pkg:/") for s in node.findall("script")]
            check(all(s in app for s in scripts), p)
            print(p, node.get("name"), node.get("extends"), *scripts)
    for ref in re.findall(r"pkg:/([^\s]+)", app["manifest"].decode()):
        check(ref in app, ref)
    cache = json.loads(app["rsc/vod_codecs.json"])
    print("Caché 4/6", len(cache["4"]), len(cache["6"]), "intersección",
          len(set(cache["4"]) & set(cache["6"])))
    with tempfile.TemporaryDirectory() as tmp:
        for p, data in app.items():
            target = Path(tmp, p)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
        print(run("ffprobe", "-v", "error", "-show_entries", "stream=codec_name,duration",
                  "rsc/intro.mp3", cwd=tmp).decode().strip())
        bsc = ROOT.parent / ".roku-tools/node_modules/.bin/bsc"
        result = subprocess.run([bsc, "--createPackage", "false", "--copyToStaging", "false"],
                                cwd=tmp, capture_output=True, text=True)
        errors = re.findall(r"^.*error BS.*$", result.stdout + result.stderr, re.M)
        print("bsc", run(bsc, "--version").decode().strip(), "salida", result.returncode, *errors, sep="\n")
        check(result.returncode == 1 and len(errors) == 2 and all(
            f"5ac93.brs:{line}:5 - error BS1104" in err
            for line, err in zip([423, 1732], errors)), "Diagnóstico distinto al de referencia")
        source = app["source/19d6e.brs"].decode().splitlines()
        test = "\n".join(source[127:143]) + """
sub Main()
    for each code in ["4", "6", "2", "A", "V"]
        label = CodecCache_CodeToLabel(code)
        print label + "=" + CodecCache_LabelToCode(label)
    end for
    print "unknown=" + CodecCache_LabelToCode("unknown")
end sub
"""
        proxy = app["components/Tasks/68d2f.brs"].decode().splitlines()
        test = "\n".join(proxy[131:193]) + "\n" + test.replace("sub Main()", "sub Main()\n" +
            "\n".join(proxy[46:52]) + """
    lf = Chr(10)
    body = "#EXTM3U" + lf + "#EXTINF:5," + lf + "10.ts" + lf
    body = body + "#EXT-X-DISCONTINUITY" + lf + "#EXTINF:5," + lf + "11.ts" + lf
    IngestManifest(body)
    IngestManifest(body)
    print m.segKeys.Count().ToStr()
    print m.headerTpl + m.segBlk["10"] + m.segBlk["11"]
""")
        tmp = Path(tmp, "isolated")
        tmp.mkdir()
        Path(tmp, "test.brs").write_text(test)
        output = run(ROOT.parent / ".xpr/node_modules/.bin/brs", "test.brs", cwd=tmp).decode()
        print(output.strip())
        check(output.startswith("2\n#EXTM3U\n#EXTINF:5,\n10.ts\n#EXTINF:5,\n11.ts\n")
              and "DISCONTINUITY" not in output, "M-02 cambió")
        check(output.strip().splitlines()[-6:] == ["H.264/AVC=4", "H.265/HEVC=6", "MPEG-2=2",
                                               "AV1=A", "VP9=V", "unknown="], "Códecs")


if __name__ == "__main__":
    import sys
    audit(Path(sys.argv[1]))
