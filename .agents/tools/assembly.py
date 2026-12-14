"""WS09–11. Compara metadatos y CIL de objetos Git sin ejecutar sus binarios."""
from hashlib import sha256
from importlib.metadata import version
from io import BytesIO
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile

import dnfile
from dncil.cil.body.reader import read_method_body_from_bytes

ROOT = Path(__file__).resolve().parents[2]
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
AUDIO = {"ProbeAudioTracks", "SanitizeIsoLang", "ClassifyAudioTrack"}
METHODS = AUDIO | {"HandleSession", "LaunchTranscode", "CheckGitHubUpdate", "GetPackageBytes"}
MARKERS = ("-var_stream_map", "-master_pl_name", "audioInfo", "handler_name",
           "language", "agroup:aud", "latam", "es-es", "und", "spa", "eng",
           "por", "fra", "jpn", "ita", "deu", "0:a:0?", "0:a:{3}?")


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def digest(data):
    return sha256(data).hexdigest()


def check(condition, message):
    if not condition:
        raise ValueError(message)


def package(data):
    with ZipFile(BytesIO(data)) as archive:
        check(not any(n.lower().endswith((".cs", ".csproj", ".pdb"))
                      for n in archive.namelist()), "Revisar fuentes incluidas")
        return int(re.search(rb"(?m)^build_version=(\d+)", archive.read("manifest"))[1])


def method(pe, row):
    body = read_method_body_from_bytes(pe.get_data(row.Rva))
    calls, markers, numbers, patterns = [], set(), [], []
    priority = []
    fields = []
    for op in body.instructions:
        code = op.opcode.name
        token = op.operand
        if code in ("call", "callvirt", "ldftn") and token.table in (6, 10):
            ref = pe.net.mdtables.tables[token.table][token.rid - 1]
            if token.table == 6 or str(ref.Name) in {
                "Start", "Kill", "WaitForExit", "WaitOne", "Sort", "RemoveRange",
                "CompareTo", "Match", "BeginErrorReadLine", "GetManifestResourceStream"
            }:
                calls.append(code + ":" + str(ref.Name))
        if code in ("ldfld", "ldflda") and token.table == 4:
            field = str(pe.net.mdtables.Field[token.rid - 1].Name)
            if field in ("Priority", "SrcAudioIndex", "IsoLang", "DisplayName", "ffmpegPath"):
                fields.append(field)
        if code == "stind.i4" and str(row.Name) == "ClassifyAudioTrack":
            priority.append(numbers[-1])
        if code == "ldstr":
            text = str(pe.net.user_strings.get(token.rid))
            markers.update(tag for tag in MARKERS if tag in text)
            if text.startswith(r"^\s*Stream") and text.endswith("Audio:"):
                patterns.append(text)
        if code.startswith("ldc.i4"):
            numbers.append(token if token is not None else int(code.split(".")[-1].replace("m1", "-1")))
    print(" ", row.Name, "firma", row.Signature.value.hex(),
          "parámetros", ",".join(str(arg.row.Name) for arg in row.ParamList),
          "CIL", body.code_size, "sha256", digest(body.get_bytes()))
    print("  enlaces", *dict.fromkeys(calls))
    print("  indicadores", sorted(markers), "enteros", numbers)
    if priority or fields:
        print("  prioridades", priority, "campos", fields)
    for pattern in patterns:
        print("  patrón de audio", pattern)
        for sample in ("Stream #0:1(spa): Audio:", "Stream #0:1[0x101](spa): Audio:",
                       "Stream #0:1[0x101]: Audio:", "Stream #0:1: Video:"):
            print("  simulación re", sample, bool(re.match(pattern, sample)))
    return patterns


def inspect(data, zips):
    pe = dnfile.dnPE(data=data)
    tables = pe.net.mdtables
    print(" CLR", pe.net.metadata.struct.Version.rstrip(b"\0").decode(),
          "flags", hex(pe.net.struct.Flags), "referencias",
          sorted(f"{a.Name}@{a.MajorVersion}.{a.MinorVersion}.{a.BuildNumber}.{a.RevisionNumber}"
                 for a in tables.AssemblyRef))
    for r in pe.net.resources:
        print(" recurso", r.name, package(r.data), digest(r.data),
              "coincide", [name for name, blob in zips.items() if r.data == blob])
    for c in tables.Constant:
        if str(getattr(c.Parent.row, "Name", "")) == "EmbeddedBuildVersion":
            print(" EmbeddedBuildVersion", int.from_bytes(c.Value.value, "little"))
    patterns = []
    for row in tables.MethodDef:
        name = str(row.Name)
        if name in METHODS or name.startswith(("<CheckGitHubUpdate>", "<ProbeAudioTracks>")):
            patterns.extend(method(pe, row))
    return patterns


def main():
    print(BASE, *(f"{lib}={version(lib)}" for lib in ("dnfile", "dncil", "pefile")))
    files = git("rev-list", "--objects", BASE).decode().splitlines()
    for line in files:
        if re.search(r"\.(cs|csproj|sln|pdb)$|/LICENSE| LICENSE", line, re.I):
            print("objeto", line)
    history = git("log", BASE, "--reverse", "--format=%H", "--",
                  "*.cs", "*.exe", "*.zip").decode().splitlines()
    patterns = []
    for rev in history:
        print("revisión", rev)
        names = git("ls-tree", "--name-only", rev).decode().splitlines()
        zips = {n: git("show", rev + ":" + n) for n in names if n.endswith(".zip")}
        for name, data in zips.items():
            print(name, package(data), digest(data))
        for name in sorted(n for n in names if n.endswith(".exe")):
            data = git("show", rev + ":" + name)
            print(name, digest(data))
            patterns.extend(inspect(data, zips))
    check(len(patterns) == 2, "Número inesperado de patrones")
    for pattern in patterns:
        check(re.match(pattern, "Stream #0:1(spa): Audio:") and
              not re.match(pattern, "Stream #0:1: Video:"), "Controles de audio")
    sample = "Stream #0:1[0x101](spa): Audio:"
    check([bool(re.match(p, sample)) for p in patterns] == [False, True],
          "Revisar cambio del patrón MPEG-TS")
    print("OK transición de reconocimiento de PID en la simulación")


if __name__ == "__main__":
    main()
