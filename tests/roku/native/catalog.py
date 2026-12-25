"""Matriz versionada de expectativas por caso, separada de secuencias locales."""

REQUIREMENT = "XPR-REQ-TOBE-ROKU-AUTONOMY"
TASK = "XPR-TSK-ASIS-C06-01"
MATRIX = {
    "RO-01": {"oracle": "app", "human": ["startup_ui"]},
    "RO-04": {"oracle": "advance", "human": ["visible_frames", "audible_audio", "live_channel_changed"]},
    "RO-05": {"oracle": "transport", "human": ["visible_frames", "audible_audio", "seek_expected"]},
    "RO-14": {"oracle": "advance", "human": ["incompatible_notice", "no_stale_notice", "visible_frames"]},
    "RO-15": {"oracle": "avc_selection", "human": ["authorized_mixed_fixture", "visible_frames"]},
    "RO-16": {"oracle": "avc_selection", "human": ["catalog_hints_hevc", "title_visible", "visible_frames"]},
    "RO-17": {"oracle": "hls_rejection", "human": ["all_variants_incompatible", "incompatible_notice", "unknown_control_separate"]},
    "RO-18": {"oracle": "hls_delegation", "human": ["rendition_groups_present", "audible_audio", "subtitles_visible"]},
}
PROMPTS = {
    "startup_ui": "¿Se vio la interfaz inicial, no sólo el icono del canal?",
    "visible_frames": "¿Se vieron cuadros de la fuente autorizada?",
    "audible_audio": "¿Se oyó audio de la fuente autorizada?",
    "live_channel_changed": "¿Se verificó el cambio entre los dos canales indicados?",
    "seek_expected": "¿La reproducción continuó en la posición de búsqueda esperada?",
    "incompatible_notice": "¿Apareció el aviso de incompatibilidad indicado en la matriz?",
    "no_stale_notice": "¿El título compatible no heredó el aviso anterior?",
    "authorized_mixed_fixture": "¿La fuente autorizada contiene AVC compatible y HEVC no admitido?",
    "catalog_hints_hevc": "¿La ficha de prueba indicaba HEVC antes de abrirla?",
    "title_visible": "¿La ficha siguió accesible pese a su etiqueta preliminar?",
    "all_variants_incompatible": "¿El inventario autorizado confirma que todas las variantes de video son incompatibles?",
    "unknown_control_separate": "¿Se comprobó por separado que el control sin CODECS no se rechazó como códec incompatible?",
    "rendition_groups_present": "¿El máster de control referencia los grupos de audio o subtítulos previstos?",
    "subtitles_visible": "¿Aparecieron los subtítulos esperados en sus intervalos?",
}
