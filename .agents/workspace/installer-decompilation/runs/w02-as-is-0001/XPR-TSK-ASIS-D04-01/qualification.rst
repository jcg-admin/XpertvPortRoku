Documentar autoridad y admisión del Installer
=============================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D04-F01 — HasUpdateAuthority requiere identidad, revisión, tamaño y URLs admitidas; updateAuthority se inicializa null y no existe proveedor auténtico. CheckGitHubUpdate retorna antes de descargar si no hay autoridad.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (521–550, 877–892)

D04-F02 — Descarga manifest, verifica versión, descarga bytes, verifica SHA/tamaño, valida ZIP/CRC/manifest, comprueba epochs, escribe provisional CreateNew y revalida antes de RetireDownload. CurrentUpdate no es confirmación atómica con proveedor externo.

Límite: No acredita ejecución nativa ni adjudicación institucional.

Evidencia: ``XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs`` (589–615, 660–829, 839–945)

D04-F03 — Inc-0017: 350 escenarios, RED 232/350 y GREEN 350/350. Inc-0018: 42 ZIP, RED 39/42 y GREEN 42/42; dos presupuestos rechazaron 7 y 1 legítimos. AUT cooperativo 11/11 vs 6/11; no proveedor auténtico, no REFACTOR independiente.

Límite: Modelo Python con Lock; composición diagnóstica, no productiva ni net48 nativa.

Evidencia: ``research/worker02/inc-0017/results.json`` (archivo completo), ``research/worker02/inc-0018/zip-results.json`` (archivo completo), ``research/worker02/inc-0018/authority-results.json`` (archivo completo), ``research/worker02/inc-0017/installer-boundaries.json`` (archivo completo)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
