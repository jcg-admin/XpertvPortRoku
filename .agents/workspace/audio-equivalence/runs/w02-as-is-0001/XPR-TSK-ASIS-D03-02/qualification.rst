Conciliar evidencia de audio y alternativas
===========================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D03-F04 — Experimento histórico de seis pistas: salida spa, spa, eng, und, fra, por; frecuencias 600, 800, 500, 700, 900, 400 Hz; seis PID distintos y canales 2. HLS productivo observado no utiliza master groups; el ensayo agrupado de cuatro omitió dos pistas.

Límite: FFmpeg real con flags extraídos; no ejecución de los tres cuerpos C#, ni reproducción Roku/Windows.

Evidencia: ``research/runs/worker02/inc-0001/bridge_audio_resources.json`` (archivo completo)

D03-F05 — Fallback -map 0:a? ante reporte ambiguo o sin pistas; límite de 32 pistas; orden por idioma/ordinal. ProbeAudioTracks comparte CanStart y presupuesto 15.5 s, sondeo local 2.5 s y stderr hasta 65,536 caracteres; máximo tres URLs y fallback libx264.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (284–414, 548–590)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
