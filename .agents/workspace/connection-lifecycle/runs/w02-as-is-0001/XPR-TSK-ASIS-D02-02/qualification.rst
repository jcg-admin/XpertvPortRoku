Documentar propietarios, transporte y cierre
============================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D02-F04 — KillActiveStream cambia época y desvincula proceso/SID/directorio bajo procLock; Kill/Wait/Dispose ocurren fuera del lock; eliminación de directorio se encola después de 250 ms. Un efecto lógico no acredita fin físico.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (790–827)

D02-F05 — HandleHlsFile comprueba SID/directorio antes y después de lectura, evita lock durante escritura de red; el resultado ya admitido puede continuar en transporte sin conceder dueño actual.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (705–789, 947–967)

D02-F06 — ShutdownAll detiene listener y retira sesión; AcceptLoop entrega clientes a ThreadPool. No hay demostración aquí de join de todos los handlers ni retiro de handles nativos.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (239–274), ``research/worker02/inc-0017/native-obligations.json`` (N01–N03, N05, N08)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
