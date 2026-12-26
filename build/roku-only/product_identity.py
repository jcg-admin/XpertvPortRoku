"""Normaliza identidad en fuentes; no empaqueta, instala ni publica."""

import argparse
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PRODUCT = ROOT / "xupertv-roku"
VERSION_KEYS = ("major_version", "minor_version", "build_version")
VERSION_SCRIPT = "source/app_identity.brs"
NOTICE = "NOTICE.txt"
TITLE_PATTERN = re.compile(r"^[A-Za-z][A-Za-z0-9_]*$")


def identity():
    """Lee una única autoridad de versión para la próxima construcción."""
    data = json.loads((HERE / "product_identity.json").read_bytes())
    if (set(data) != {"title", "version"} or data["title"] != "XuperTV"
            or set(data["version"]) != set(VERSION_KEYS)
            or any(type(value) is not int or not 0 <= value <= 65535
                   for value in data["version"].values())):
        raise ValueError("Invalid product identity configuration")
    return {"title": data["title"],
            **{key: str(data["version"][key]) for key in VERSION_KEYS}}


def fields(text):
    """Interpreta el manifest estricto: no admite claves ambiguas."""
    result = {}
    for line in text.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        key, sep, value = line.partition("=")
        if not sep or not TITLE_PATTERN.fullmatch(key) or key in result:
            raise ValueError("Invalid or duplicate manifest field")
        result[key] = value
    return result


def render_manifest(text):
    """Sustituye sólo metadatos visibles y versión; preserva todas las demás líneas."""
    fields(text)
    approved = identity()
    removed = {*approved, "subtitle", "copyright"}
    lines = [line for line in text.splitlines() if line.partition("=")[0] not in removed and line != "# Application metadata"]
    technical = "\n".join(lines).strip()
    return ("# Application metadata\n"
            + "".join(f"{name}={value}\n" for name, value in approved.items())
            + "\n" + technical + "\n")


def replace_once(text, pattern, replacement):
    changed, count = re.subn(pattern, replacement, text)
    if count != 1:
        raise ValueError(f"Unrecognized identity hook: {pattern}")
    return changed


def add_script(xml):
    if f'pkg:/{VERSION_SCRIPT}"' in xml:
        return xml
    return replace_once(xml, r"(?m)^  <children>",
                        f'  <script type="text/brightscript" uri="pkg:/{VERSION_SCRIPT}" />\n  <children>')


def normalize_source(relative, text):
    """Transforma de forma determinista sólo los consumidores de identidad."""
    if relative == "manifest":
        return render_manifest(text)
    if relative == "components/SettingsScreen.xml":
        if 'id="appVersion"' not in text:
            text = replace_once(text, r'<Label text="[^"]+" (?=translation="\[830,(?:965|1010)\]")',
                                '<Label id="appVersion" text="XuperTV" ')
        return add_script(text)
    if relative == "components/41e70.brs":
        if 'FindNode("appVersion")' not in text:
            text = replace_once(text, r"(?m)^    hw = Hardware_Detect\(\)$",
                                '    m.top.FindNode("appVersion").text = AppVersionLabel(CreateObject("roAppInfo"))\n'
                                '    hw = Hardware_Detect()')
        return text
    if relative == "components/HomeScreen.xml":
        if '<AppIdentityLabel id="buildFooter"' not in text:
            text = replace_once(text, r'(?s)<Label id="buildFooter" text="[^"]*"([^>]*>.*?)</Label>',
                                r'<AppIdentityLabel id="buildFooter" text="XuperTV"\1</AppIdentityLabel>')
        return text
    if relative == "components/DebugScreen.xml":
        return add_script(text)
    if relative == "components/03fa1.brs":
        if not any(hook in text for hook in ("AppVersionLabel(ai)", "ReadAppTitleVersionLabel(ai)")):
            text = replace_once(text, r'(?m)^    t = t \+ "Version del canal:.*$',
                                '    t = t + "Versión del canal: " + AppVersionLabel(ai) + Chr(10)')
        return text
    raise ValueError(f"Unmanaged product identity source: {relative}")


NORMALIZED_SOURCES = (
    "manifest", "components/SettingsScreen.xml", "components/41e70.brs",
    "components/HomeScreen.xml", "components/DebugScreen.xml", "components/03fa1.brs",
)


def component_paths(relative):
    from component_names import alternatives

    route_file = HERE / "semantic/runtime_source_moves.json"
    aliases = json.loads(route_file.read_bytes()) if route_file.is_file() else {}
    return alternatives(aliases, relative)


def stamp(tree):
    """Proyecta el contrato de versión sin crear ningún artefacto instalable."""
    if (tree / "source/AppTitleVersionLabel.brs").is_file():
        manifest = tree / "manifest"
        manifest.write_text(render_manifest(manifest.read_text()))
        return
    for relative in NORMALIZED_SOURCES:
        candidates = component_paths(relative)
        selected = [tree / name for name in candidates if (tree / name).is_file()]
        if not selected and relative in ("components/DebugScreen.xml", "components/03fa1.brs"):
            continue  # El perfil Roku-only deliberadamente omite Debug.
        if len(selected) != 1:
            raise ValueError(f"Missing or ambiguous identity source: {relative}")
        path = selected[0]
        path.write_text(normalize_source(relative, path.read_text()))


def verify(tree):
    """Rechaza desviaciones entre el árbol productivo y el registro de identidad."""
    text = (tree / "manifest").read_text()
    if text != render_manifest(text):
        raise ValueError("The manifest differs from canonical product identity")
    if not all(sum((tree / option).is_file() for option in component_paths(name)) == 1
               for name in (VERSION_SCRIPT, NOTICE, "components/AppIdentityLabel.xml", "components/AppIdentityLabel.brs")):
        raise ValueError("Missing runtime identity function or historical notice")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--source", type=Path, default=PRODUCT)
    cli.add_argument("--stamp", action="store_true", help="Actualiza exclusivamente metadatos y leyendas.")
    args = cli.parse_args()
    if args.stamp:
        stamp(args.source)
    verify(args.source)
    print("PASS XuperTV product identity")


if __name__ == "__main__":
    main()
