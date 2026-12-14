Clasificar utilidad de pruebas Desktop
======================================

:Estado: awaiting_review
:Perspectiva: AS-IS privado
:Revisión: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``

D05-F04 — Se verificaron bytes de cinco arneses STA, cuatro declaraciones de perfil y sus fuentes, y dos recursos históricos; sin recompilar ni ejecutar. NativeLifecycleProbe y NativeOwnerProbe permanecen en su ruta original.

Límite: Disponibilidad de Windows STA no acreditada; referencias net48 y CoreCLR no son sustituto.

Evidencia: ``research/worker02/inc-0017/native-obligations.json`` (archivo completo), ``research/worker02/inc-0006/NativeLifecycleProbe.cs`` (archivo completo), ``research/worker02/inc-0008/NativeOwnerProbe.cs`` (archivo completo), ``research/worker02/inc-0011/NativeListenerProbe.cs`` (archivo completo), ``research/worker02/inc-0012/NativeCallbackProbe.cs`` (archivo completo), ``research/worker02/inc-0012/NativeEntryProbe.cs`` (archivo completo)

Plan y replanificación
---------------------

WIP 1; priorizar P0. Cotejo de fuentes y evidencia existente, sin repetir experimentos adjudicados. La recuperación del repositorio fue necesaria por ausencia de .git en el directorio previo. El esquema genérico de estado no admite el PBI ASIS; se conserva el identificador contractual y se solicita disposición. No se acredita DoD institucional, revisión independiente pendiente.
