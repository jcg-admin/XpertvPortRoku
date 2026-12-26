# Watchdog de Vivo: capa para el siguiente candidato

La segunda notificación de buffering del mismo intento renovaba el plazo
de espera, aun sin progreso. La capa futura conserva el temporizador de
buffering cuando coinciden tipo y generación. Los cambios reales de fase
o intento mantienen la lógica de reemplazo.

En un árbol temporal, aplique primero `channel-profile-0003.patch` y
`catalog-recovery.patch` de la revisión integrada. Antes del cambio,
ejecute `python -B .agents/tools/roku/run_live_watch_replay.py STAGE BRS --expected red`.
Compruebe que el blob de `components/17c82.brs` empieza por `4da305c`
y aplique `build/roku-only/future-live-watch-overlay.patch` desde STAGE
con `git apply --unidiff-zero --whitespace=error`; repita con
`--expected green`. Use brs 0.45.0 y BrighterScript 0.73.9, sin empaquetado
ni despliegue en esta evaluación.

La capa no está activada en ningún perfil entregado. No cambia los ZIP
0004/LAB ni demuestra el tiempo de recuperación en un Roku físico.
