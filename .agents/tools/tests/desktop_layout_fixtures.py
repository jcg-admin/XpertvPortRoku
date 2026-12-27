"""Materializa fuentes exactas sólo en laboratorios de pruebas de rutas."""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[3]
BRIDGE = Path("xupertv-desktop/bridge/XuperTvBridge.cs")
INSTALLER = "xupertv-desktop/installer/XuperTvInstaller.cs"
RETIREMENT = (
    ".agents/workspace/build-engineering/runs/coord-two-product-scope/"
    "installer-retirement.json"
)


def bridge_paths():
    """Selecciona únicamente los Compile explícitos de la fuente productiva."""
    project = ET.parse(ROOT / BRIDGE.with_suffix(".csproj"))
    names = [member.attrib["Include"] for member in project.findall("./ItemGroup/Compile")]
    if not names or names[0] != BRIDGE.name or len(names) != len(set(names)):
        raise ValueError("Unexpected Bridge inputs for layout fixture")
    if any(not name.endswith(".cs") or "/" in name or "\\" in name for name in names):
        raise ValueError("Expected explicit local Bridge source names")
    return tuple(BRIDGE.with_name(name) for name in names)


def stage_bridge(lab, relative):
    """Usa los mismos bytes en ambas ubicaciones del localizador."""
    target = lab / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    staged = []
    for source in bridge_paths():
        member = target if source == BRIDGE else target.with_name(source.name)
        member.write_bytes((ROOT / source).read_bytes())
        staged.append(member)
    return staged


def archived_installer_bytes():
    """Lee el objeto local archivado, sin materializarlo en el checkout."""
    receipt = json.loads((ROOT / RETIREMENT).read_bytes())
    member = receipt["archived_files"][INSTALLER]
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    env.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    git = ["git", "-C", str(ROOT), "-c", "protocol.allow=never"]
    reference = f"{receipt['archive_commit']}:{INSTALLER}"
    oid = subprocess.check_output([*git, "rev-parse", "--verify", reference], env=env).strip()
    if oid.decode("ascii") != member["git_blob"]:
        raise ValueError("Installer archive Git blob does not match its receipt")
    raw = subprocess.check_output([*git, "cat-file", "blob", oid.decode("ascii")], env=env)
    if len(raw) != member["size_bytes"] or hashlib.sha256(raw).hexdigest() != member["sha256"]:
        raise ValueError("Installer archive bytes do not match their receipt")
    return raw


def stage_installer(lab, relative):
    """Provisiona únicamente el fixture histórico del localizador."""
    target = lab / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(archived_installer_bytes())
    return [target]


def remove_staged(paths):
    for path in paths:
        path.unlink()
