"""Inventario de distribuciones activas y bibliotecas ELF en Debian."""
from collections import defaultdict
from importlib import metadata
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tomllib

tools = Path(os.environ["XPR_TOOLS"])
root = Path(__file__).resolve().parents[2]


def output(*cmd):
    return subprocess.check_output(cmd, text=True)


def row(*fields):
    print(*fields, sep="\t")


row("origen", "consumidor", "paquete", "versión", "licencia_declarada", "estado")
packages = tomllib.loads((root / "uv.lock").read_text())["package"]
deps = {p["name"]: p.get("dependencies", []) for p in packages}
groups = next(p["dev-dependencies"] for p in packages if "virtual" in p["source"])
for group, direct in sorted(groups.items()):
    todo = list(direct)
    seen = set()
    while todo:
        name = todo.pop()["name"]
        if name not in seen:
            seen.add(name)
            todo.extend(deps[name])
    for name in sorted(seen):
        dist = metadata.distribution(name)
        info = dist.metadata
        license_id = info.get("License-Expression") or ", ".join(
            c.split(" :: ")[-1] for c in info.get_all("Classifier", [])
            if c.startswith("License ::")) or info.get("License")
        row("PyPI", group, name, dist.version, license_id or "sin dato",
            "directa" if name in [d["name"] for d in direct] else "transitiva")

for tool, folder in [("bsc", ".roku-tools"), ("brs", ".xpr")]:
    directory = tools / "node" / folder
    lock = json.loads((directory / "package-lock.json").read_text())["packages"]
    for name, item in sorted(lock.items()):
        if name:
            installed = directory / name / "package.json"
            if installed.exists():
                if json.loads(installed.read_text())["version"] != item["version"]:
                    sys.exit(name)
                status = "directa" if name.split("/")[-1] in lock[""]["dependencies"] else "transitiva"
            else:
                if not item.get("optional"):
                    sys.exit(name)
                status = "opcional ausente"
            row("npm", tool, name, item["version"], item.get("license", "sin dato"), status)

libraries = defaultdict(set)
for cmd in ("ffmpeg", "ffprobe", "dot", "java", "ss", "strace", "objdump", "curl",
            str(tools / "dotnet/dotnet"), sys.executable):
    for file in re.findall(r"\s(/[^ ]+) \(", output("ldd", shutil.which(cmd))):
        libraries[str(Path(file).resolve())].add(Path(cmd).name)
owners = defaultdict(set)
for line in output("dpkg-query", "-S", *sorted(libraries)).splitlines():
    name, path = line.split(": ", 1)
    owners[name].update(libraries[path])
for name, consumers in sorted(owners.items()):
    label = name.split(":")[0]
    file = Path("/usr/share/doc") / label / "copyright"
    licenses = re.findall("^License: (.+)$", file.read_text(errors="replace"), re.M) if file.exists() else []
    row("Debian", ",".join(sorted(consumers)), name, output("dpkg-query", "-W", "-f=${Version}", name),
        ", ".join(sorted(set(licenses))) or f"consultar {file}", "ELF")
