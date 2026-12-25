Selección HEVC explícitamente incompatible sin Bridge
====================================================

Base: 63ded07. Candidato evaluado con Node 22.16.0 (SHA contractual),
npm 10.9.2 y brs 0.45.0 (lockfile de la misma revisión). Dobles
de capacidad, metadata, CDNs y efectos; direcciones .invalid.

RED: 16 PASS y 5 FAIL. Sin Bridge y con HEVC incompatible se elegía
la variante y se invocaba reproducción directa, sin estado terminal;
con AVC presente el conjunto de fallback aún retenía HEVC.

GREEN: 21 PASS y 0 FAIL. Excluir variantes HEVC sólo si el perfil dice
explícitamente que no admite HEVC y no se configuró Bridge. Sin
alternativa, publicar PLAYBACK_FAILED/nocodec, sin intentar Video ni
Bridge; candidato Bridge y variantes incompatibles no se conservan.
Con AVC alternativo elegir AVC; no se cambia la ruta de HEVC
compatible, Bridge configurado ni capacidad indeterminada.

Los fixtures amplían coord-roku-initial-routing de 63ded07 y usan
las etiquetas devueltas por Hardware_CodecSupported. Las dos fases
extraen literalmente TryStartVod y VodVariantScore de base.brs y
candidate.brs, respectivamente. Ejecución: python3 -I -B extract.py
FUENTE PROGRAMA; luego brs -r canal check_value.brs PROGRAMA. Se
verificaron el estado de salida, las líneas individuales y FAILURES.

Límite: no demuestra reproducción física, decodificación, servicios,
Bridge/FFmpeg efectivos ni política para otros codecs. Campaña
dirigida no aditiva. No modifica árbol oficial ni realiza OTA.
