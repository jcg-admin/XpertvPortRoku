"""T07. Comprueba las diferencias conocidas sin cargar los ensamblados en el CLR."""
import hashlib
from importlib.metadata import version
from io import BytesIO
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile

import dnfile

from project_management_source_paths import HISTORICAL_APP

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "xupertv-roku"


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    # B-02 compara la publicación histórica con las fuentes del mismo árbol.
    base = "69f16dbf8b92c69e951904a8552827864980c98d"
    data = subprocess.check_output(["git", "show", base + ":" + path.relative_to(ROOT).as_posix().replace("xupertv-roku", HISTORICAL_APP, 1)],
                                   cwd=ROOT)
    print(path.name, len(data), hashlib.sha256(data).hexdigest())
    return data


def inspect(name, stem, form, audio):
    source = read(APP / "installer" / (stem + ".cs")).decode("utf-8-sig")
    assembly = dnfile.dnPE(data=read(ROOT / (name + ".exe")))
    tables = assembly.net.mdtables
    cls, = [row for row in tables.TypeDef if str(row.TypeName) == form]
    # En estos dos archivos el formulario es la última clase de nivel superior.
    body = source.split("public class " + form + " : Form", 1)[1]
    declarations = set(re.findall(
        r"^        (?:private|public) (?:static )?[\w<>, \[\]]+ (\w+)\(", body, re.M))
    methods = {str(m.row.Name) for m in cls.MethodList
               if not str(m.row.Name).startswith((".", "<"))}
    print(form, "C#", len(declarations), "MethodDef", len(methods),
          "solo EXE", sorted(methods - declarations), "solo C#", sorted(declarations - methods))
    check(methods == declarations | audio and not audio & declarations,
          "Cambió la correspondencia de métodos")
    for method in sorted(audio | ({"LaunchTranscode", "KillActiveStream"} if audio
                                  else {"GetPackageBytes", "CheckGitHubUpdate"})):
        row, = [m.row for m in cls.MethodList if str(m.row.Name) == method]
        check(row.Rva > 0, method)
        print(method, "RVA", hex(row.Rva))
    return source, assembly


def build(data):
    with ZipFile(BytesIO(data)) as archive:
        check(archive.testzip() is None, "CRC incorrecto")
        return int(re.search(rb"(?m)^build_version=(\d+)", archive.read("manifest"))[1])


def main():
    print("dnfile", version("dnfile"), "pefile", version("pefile"))
    inspect("XuperTV-Puente-PC", "XuperTvBridge", "BridgeForm",
            {"SanitizeIsoLang", "ClassifyAudioTrack", "ProbeAudioTracks"})
    source, installer = inspect("XuperTV-Instalador", "XuperTvInstaller", "MainForm", set())
    field, = [c for c in installer.net.mdtables.Constant
              if str(getattr(c.Parent.row, "Name", "")) == "EmbeddedBuildVersion"]
    check(field.Type == 8, "Se esperaba Int32")
    compiled = int.from_bytes(field.Value.value, "little", signed=True)
    declared = int(re.search(r"const int EmbeddedBuildVersion = (\d+);", source)[1])
    print("EmbeddedBuildVersion C#", declared, "EXE", compiled)
    resource, = [r for r in installer.net.resources if str(r.name) == "XuperTV-v3-fixed.zip"]
    print("ManifestResource", resource.name, len(resource.data), hashlib.sha256(resource.data).hexdigest())
    old = read(ROOT / "XuperTV-v3-fixed.zip")
    current = read(ROOT / "XuperTV-vManguangua-fixed.zip")
    versions = (build(old), build(current), build(resource.data))
    print("build_version v3, Manguangua, recurso", versions)
    check((declared, compiled) == (47, 49) and versions == (47, 49, 49)
          and resource.data == current and resource.data != old, "Revisar la distribución")
    print("OK diferencias de referencia reproducidas")


if __name__ == "__main__":
    main()
