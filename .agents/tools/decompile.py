"""Metadatos de herramienta conservados para el verificador de perfiles."""
from hashlib import sha256
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VERSION = "9.1.0.7988"
PACKAGE = f"ilspycmd.{VERSION}.nupkg"
HASH = "2b5058f5ccc164c33b7aabf1a5eb0cf3d3a6af6c145aaf58efd3ed891443af7c"
PRIVATE = ROOT.parent / ".xpr-private"


def sha(path):
    """Calcula identidad del archivo sin interpretarlo ni ejecutarlo."""
    return sha256(path.read_bytes()).hexdigest()
