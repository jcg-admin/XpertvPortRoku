"""Resuelve exclusivamente aliases declarados de fuentes de un perfil explícito."""
import json
from pathlib import Path
from zipfile import ZipFile


SCRIPT_ALIASES = json.loads(
    (Path(__file__).resolve().parent / "semantic/runtime_source_moves.json").read_bytes()
)


def read_script(source, historical):
    """Exige un solo miembro histórico o vigente; nunca busca por basename."""
    current = SCRIPT_ALIASES.get(historical, historical)
    allowed = {historical, current}
    if source.is_dir():
        matches = [key for key in allowed if (source / key).is_file()]
        if len(matches) != 1:
            raise ValueError(f"Missing or ambiguous script: {historical}")
        return (source / matches[0]).read_bytes()
    with ZipFile(source) as archive:
        return read_archive_script(archive, historical)


def read_archive_script(archive, historical):
    """Conserva validación de identidad del ZIP a cargo del llamador."""
    allowed = {historical, SCRIPT_ALIASES.get(historical, historical)}
    matches = [key for key in archive.namelist() if key in allowed]
    if len(matches) != 1:
        raise ValueError(f"Missing or ambiguous script: {historical}")
    return archive.read(matches[0])
