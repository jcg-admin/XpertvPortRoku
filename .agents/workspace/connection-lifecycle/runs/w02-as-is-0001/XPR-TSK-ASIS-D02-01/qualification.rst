Mapear contrato Bridge de solicitud y retiro
============================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D02-F01 — BridgeTask captura generation y devuelve resultado correlacionado; OnBridgeSessionResult descarta nodos distintos y generaciones antiguas. TryStartVodViaBridge borra SID antes de que llegue el resultado: una admisión puede existir sin SID conocido en Roku.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/components/Tasks/BridgeTask.brs`` (6, 88–124), ``XuperTV Roku vmanguangua fixed/components/5ac93.brs`` (787–844), ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (481–580)

D02-F02 — STOP con SID distinto devuelve 409; sin SID el encabezado es omitido y KillActiveStream puede retirar al propietario vigente. No interpretar ausencia de SID como identificación del dueño.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/components/5ac93.brs`` (848–860), ``XuperTV Roku vmanguangua fixed/components/Tasks/BridgeTask.brs`` (53–84), ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (440–455, 790–827)

D02-F03 — El resultado histórico 200 puede llegar tras dos sucesores o después de detener al sucesor; no acredita propietario vigente.

Límite: Fixture FFmpeg reproducido funcionalmente por Coordinación, no igualdad binaria completa; no nueva prueba.

Evidencia: ``research/worker02/inc-0017/bridge-boundaries.json`` (archivo completo), ``research/worker02/inc-0016/README.rst`` (archivo completo)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
