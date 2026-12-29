"""Compara inventarios de salidas sin atribuir capacidad a un reproductor."""

from dataclasses import dataclass


@dataclass(frozen=True)
class Stream:
    """Pista con clave estable y tiempos relativos a una misma línea temporal."""

    key: str
    kind: str
    codec: str
    start_ms: int
    end_ms: int
    language: str = ""


def _index(streams):
    indexed = {}
    for stream in streams:
        if (
            not isinstance(stream, Stream)
            or not isinstance(stream.key, str)
            or not stream.key.strip()
            or stream.key in indexed
            or stream.kind not in ("video", "audio", "subtitle")
            or not isinstance(stream.codec, str)
            or stream.codec.strip().lower() in ("", "unknown", "none")
            or not isinstance(stream.language, str)
            or type(stream.start_ms) is not int
            or type(stream.end_ms) is not int
            or not 0 <= stream.start_ms < stream.end_ms
        ):
            raise ValueError("Invalid or duplicate stream record")
        indexed[stream.key] = stream
    if not indexed:
        raise ValueError("Expected at least one stream")
    return indexed


def validate_streams(declared, observed, *, tolerance_ms):
    """Exige inventario exacto bajo una tolerancia de tiempo explícita.

    Las claves deben estar vinculadas a cada pista por el llamante, no por
    posición en el inventario. Esto no autentica la observación ni prueba
    audibilidad, renderizado de subtítulos o sincronía muestra por muestra.
    """
    if type(tolerance_ms) is not int or tolerance_ms < 0:
        raise ValueError("Expected a nonnegative integer timeline tolerance")
    expected = _index(declared)
    actual = _index(observed)
    if expected.keys() != actual.keys():
        raise ValueError("Observed stream inventory differs")
    for key, wanted in expected.items():
        found = actual[key]
        if (found.kind, found.codec, found.language) != (wanted.kind, wanted.codec, wanted.language):
            raise ValueError("Observed stream metadata differs")
        if (
            abs(found.start_ms - wanted.start_ms) > tolerance_ms
            or abs(found.end_ms - wanted.end_ms) > tolerance_ms
        ):
            raise ValueError("Observed stream timeline differs")
