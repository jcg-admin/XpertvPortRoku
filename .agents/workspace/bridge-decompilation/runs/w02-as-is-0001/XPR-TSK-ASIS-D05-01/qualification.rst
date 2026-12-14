Mapear propiedad STA y ciclo de formularios
===========================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D05-F01 — Bridge Main [STAThread] y Application.Run; Load encola BeginSetup, BeginInvoke devuelve preparación al formulario, StartServer inicia hilo de aceptación; FormClosing llama ShutdownAll. Log/SetStreamLabel usan BeginInvoke.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs`` (19–26, 68–75, 186–274, 1096–1120)

D05-F02 — Installer Main [STAThread], Shown llama CheckGitHubUpdate, FormClosed incrementa packageEpoch y retira descarga; PostPackage captura InvalidOperationException y revalida en callback. Otras colas UI no quedan acreditadas por este contrato.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (79–88, 348–373, 865–875, 1512–1520)

D05-F03 — N01–N08 conservadas, sin ejecución nativa; distinguir cierre del formulario, retiro del listener, callbacks, provisionales, respuesta HTTP y proceso FFmpeg.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``research/worker02/inc-0017/native-obligations.json`` (archivo completo)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
