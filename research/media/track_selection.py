"""Resuelve índices del inventario observado de una sola entrada FFprobe."""


def select_track_maps(streams, audio_language, subtitle_language):
    """Devuelve mapas FFmpeg por índice global, sin elegir idiomas ambiguos.

    None desactiva subtítulos de manera explícita. El llamante debe usar
    el mismo archivo observado para el input 0; no hay identidad entre
    archivos ni prueba de que una etiqueta describa el audio reproducido.
    """
    seen = set()
    inventory = []
    for stream in streams:
        index = stream["index"]
        if type(index) is not int or index < 0 or index in seen:
            raise ValueError("Invalid or duplicate observed stream index")
        seen.add(index)
        inventory.append(stream)

    def select(kind, language):
        if not isinstance(language, str) or not language.strip():
            raise ValueError("Expected an explicit track language")
        matches = [stream["index"] for stream in inventory
                   if stream["codec_type"] == kind
                   and stream.get("tags", {}).get("language") == language]
        if len(matches) != 1:
            raise ValueError("Missing or ambiguous selected track")
        return f"0:{matches[0]}"

    maps = (select("audio", audio_language),)
    if subtitle_language is not None:
        maps += (select("subtitle", subtitle_language),)
    return maps
