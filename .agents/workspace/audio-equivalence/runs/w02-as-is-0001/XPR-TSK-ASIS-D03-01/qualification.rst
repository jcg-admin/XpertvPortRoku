Inventariar funciones multimedia de Bridge
==========================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D03-F01 — FindFfmpeg y DetectEncoder identifican ffmpeg.exe y prueban qsv, nvenc, amf; LaunchTranscode sólo selecciona ramas qsv, nvenc o libx264 (else). El nombre detectado amf no demuestra uso real de h264_amf.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (1027–1095, 593–645)

D03-F02 — ProbeAudioTracks ejecuta FFmpeg y lee stderr, no FFprobe; AudioMap ordena y emite mapeo; LaunchTranscode recodifica video H.264 y audio AAC estéreo y genera HLS event con segmentos TS de 2 s. No es remux sin recodificación.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (318–414, 593–705)

D03-F03 — TsAudioProxy trabaja con entradas PMT y PID de audio; selección/señalización no equivale a transcodificación. La fuente privada difiere del baseline AS-IS.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/components/Tasks/TsAudioProxy.brs`` (667–762, 795–806)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
