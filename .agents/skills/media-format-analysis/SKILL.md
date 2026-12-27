---
name: media-format-analysis
description: Distingue códec, contenedor y transporte en rutas MP4, TS y HLS; úsala al revisar variantes, mapas de inicialización, secuencias o grupos de pistas.
---

# Análisis multimedia

Registra por separado lo declarado en metadatos, lo observado en un
fixture y lo que puede decodificar el dispositivo. Un código 200 no
acredita un segmento completo ni la reproducción.

- Antes de modificar una ventana HLS, prepara un caso nominal y un
  contraejemplo: medio vs máster, ventana repetida/terminal,
  discontinuidad, inicialización fMP4 o extents distintos del mismo
  archivo. Preserva la relación del segmento con su mapa y rango.
- No reasignes una URI relativa desde una copia o redirección sin saber
  el origen efectivo. Si faltan los datos para reconstruir, conserva la
  entrega original o registra la limitación; no adivines.
- Para pruebas de proceso usa el arnés local
  `build/roku-only/hls/run_direct_media.mjs` según el procedimiento
  Windows existente. Sólo patrones de video y silencio sintéticos, en
  loopback, con binarios verificados. Distingue análisis, transporte y
  decodificación de software de la ejecución en Roku.
- No copies medios ni examines rutas de acceso protegido. Sigue
  [TDD](../test-driven-development/SKILL.md) cuando cambie la política.
