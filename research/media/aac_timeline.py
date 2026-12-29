"""Oráculo para AAC-LC fijo de 48 kHz, 1024 muestras por unidad."""

PTS_MODULUS = 1 << 33
AAC_FRAME_TICKS = 1024 * 90_000 // 48_000


def check_aac_timeline(segments, expected_tracks):
    """Comprueba PTS enteros a 90 kHz por identidad de pista esperada.

    El llamador vincula primero cada identidad lógica con la pista observada.
    No compara límites de segmentos con PTS de video ni admite resets.
    """
    if not segments or not expected_tracks:
        raise ValueError("Missing segment or expected track inventory")
    previous = {}
    for index, tracks in enumerate(segments):
        if tracks.keys() != expected_tracks:
            raise ValueError(f"Unexpected track inventory in segment {index}")
        for track, timestamps in tracks.items():
            if not timestamps:
                raise ValueError(f"{track}: no access units in segment {index}")
            for pts in timestamps:
                if type(pts) is not int:
                    raise ValueError(f"{track}: expected integer PTS in segment {index}")
                if track in previous:
                    delta = (pts - previous[track]) % PTS_MODULUS
                    if delta != AAC_FRAME_TICKS:
                        raise ValueError(
                            f"{track}: discontinuous PTS in segment {index}"
                        )
                previous[track] = pts
