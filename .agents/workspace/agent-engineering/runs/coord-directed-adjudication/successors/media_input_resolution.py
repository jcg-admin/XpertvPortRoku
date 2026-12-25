"""Verifica identidades de medios sin decodificar ni procesar contenido."""

import stat
from pathlib import Path

from manifest_locator_resolution import canonical, verify_bytes


def resolve_media(root, entries, requested):
    """Usa identidad completa y conserva ámbitos separados para ambas playlists."""
    if not root.is_absolute() or root.resolve() != root or not root.is_dir():
        raise ValueError("An explicit canonical root is required")
    index = {}
    for item in entries:
        key = canonical(item["path"])
        if key in index:
            raise ValueError(f"Duplicate media locator: {key}")
        index[key] = item
    output = []
    if len(requested) != len(set(requested)):
        raise ValueError("Duplicate requested input")
    for key in requested:
        key = canonical(key)
        if key not in index:
            raise ValueError(f"Undeclared media input: {key}")
        item = index[key]
        path = root / key
        if path.resolve() != path or not path.is_file():
            raise ValueError(f"Missing or indirect media input: {key}")
        mode = "100755" if path.stat().st_mode & stat.S_IXUSR else "100644"
        if mode != item["mode"]:
            raise ValueError(f"Unexpected media file mode: {key}")
        verify_bytes(path.read_bytes(), {**item, "git_blob": item["blob"]})
        output.append({"path": key, "revision": item["revision"],
                       "context": Path(key).parent.as_posix(),
                       "sha256": item["sha256"], "execution_authorized": False})
    return output
