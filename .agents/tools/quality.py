"""Prueba aislada B-01 con brs, sin SceneGraph ni llamadas de red."""
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
from project_management_source_paths import revision_app

APP = "xupertv-roku/"
BASE = "60dde2aeaad7579c85d13ed84d5016ab170926f2"
BRS = shutil.which("brs") or ROOT.parent / ".xpr/node_modules/.bin/brs"
# brs 0.45 devuelve Integer al leer "540" con Val y rechaza ese retorno
# en VodTrackNumber (Float). Usamos decimales para ejercitar Int sin alterar el código.
CASES = [
    ('VodTrackHeight({height: "540.5"}, {height: 720}, "4K")', "540"),
    ('VodTrackHeight({}, {pixelHeight: "900.5"}, "HD")', "900"),
    ('VodTrackHeight({}, {}, "UHD")', "2160"),
    ('VodTrackHeight({}, {}, "1440p")', "1440"),
    ('VodTrackHeight({}, {}, "FHD")', "1080"),
    ('VodTrackHeight({}, {}, "HD")', "720"),
    ('VodTrackHeight({}, {}, "SD")', "480"),
    ('VodTrackHeight({}, {}, "")', "0"),
    ('VodVariantLabel({audioInfo: "es", quality: " HD ", height: 480, codec: "AVC"})',
     "Español · HD · AVC"),
    ('VodVariantLabel({quality: " ", height: 720})', "720p"),
    ('VodVariantLabel({})', "Pista principal"),
]


def read(path, revision):
    if revision:
        return subprocess.check_output(
            ["git", "show", revision + ":" + revision_app(ROOT, revision) + "/" + path], cwd=ROOT, text=True)
    return (ROOT / APP / path).read_text(encoding="utf-8")


def extract(source, name):
    matches = re.findall(rf"^function {name}\(.*?^end function\b", source, re.M | re.S)
    if len(matches) != 1:
        raise ValueError(name)
    return matches[0]


def test(revision):
    player = read("components/5ac93.brs", revision)
    functions = [extract(read("source/d29a3.brs", revision), "SafeStr")]
    functions.extend(extract(player, name) for name in (
        "VodTrackNumber", "VodTrackHeight", "SingleLangName", "LangName", "VodVariantLabel"))
    program = functions + ["sub Main()"] + ["print " + expr for expr, _ in CASES] + ["end sub"]
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "quality.brs").write_text("\n".join(program), encoding="utf-8")
        result = subprocess.run([BRS, "quality.brs"], cwd=tmp, check=True,
                                stdout=subprocess.PIPE, text=True, timeout=20)
    actual = [line.strip() for line in result.stdout.splitlines()]
    expected = [value for _, value in CASES]
    if actual != expected:
        raise AssertionError((actual, expected))
    print(revision or "Actual", len(actual), "casos correctos", actual)


if __name__ == "__main__":
    test(BASE)
    test(None)
