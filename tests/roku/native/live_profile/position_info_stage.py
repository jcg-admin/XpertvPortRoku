"""Compone el observador LAB opt-in; no crea ZIP ni escribe el perfil base."""
from pathlib import Path

HERE = Path(__file__).resolve().parent


def append_position_info(observer: bytes) -> bytes:
    """Reutiliza los límites de emisión del LAB sin registrar muestras crudas."""
    marker = b"    m.xprEmitted = m.xprEmitted + 1\n"
    if observer.count(marker) != 1:
        raise ValueError("Unsupported LAB observer source")
    addition = b"    XprAddRenderEvidence(row, kind, elapsed)\n"
    return observer.replace(marker, addition + marker) + b"\n" + (HERE / "position_info.brs").read_bytes()
