Documentar instalación y configuración actual
=============================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D04-F04 — GetPackageBytes selecciona ruta externa existente, recurso embebido o ZIP local. BtnInstall_Click captura bytes y configuración, encola consulta del dispositivo, desafío Digest y subida; esta ruta no es CheckGitHubUpdate. No extender validación OTA a toda selección manual por inferencia.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (432–466, 1207–1303)

D04-F05 — ConfigPath/LoadSavedConfig/SaveConfig persisten IP y usuario, no contraseña en installer.cfg. publicar_ota.py contiene flujo de kit/build separado del actualizador ZIP; no fue ejecutado ni se leyó configuración real.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (374–405), ``XuperTV Roku vmanguangua fixed/installer/publicar_ota.py`` (20–48 y build_all)

D04-F06 — La meta de distribución futura es ZIP por Developer Mode y navegador; no es descripción de la implementación histórica ni autorización de retirar Installer.

Límite: No se ejecutó instalación, escaneo, OTA ni build.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (1207–1303)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
