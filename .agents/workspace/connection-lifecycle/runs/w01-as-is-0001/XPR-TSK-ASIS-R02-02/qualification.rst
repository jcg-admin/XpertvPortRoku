Documentar intención de seek y parada
=====================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R02-02.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

BR-04
~~~~~

TryStartVodViaBridge transfiere pendingVodSeek a startSec y lo pone en cero
antes del resultado. El error vigente no restaura ese valor.
SwitchVodVariantByIndex guarda CurPos si mayor que 3; OnVideoState consume
un pendiente positivo al observar playing en VOD.

Límite: Consumo de intención no acredita seek efectivamente aplicado por
Video.

Siguiente control: Adjudicar política de conservar, transferir, descartar o
restaurar.

BR-05
~~~~~

S1 registra consumo antes del disparo del fallback; S2 cerca el Timer
retirado. B3 rechaza un positivo del Bridge retirado, pero un playing de
nodo ajeno inyectado escribe seek 31 sobre el Video actual.

Límite: B3 inyecta seek y llama LaunchVodStream explícitamente; no ejecuta
Timer ni acredita evento ajeno nativo.

Siguiente control: Cualificar procedencia de playing y confirmación de seek
con SceneGraph.

BR-06
~~~~~

OnControlChanged(stop) incrementa vodGen/liveGen, limpia seek, solicita
STOP, descarta referencias y detiene Video. RetireVodSelection puede retirar
propietario sin cambiar generation.

Límite: STOP solicitado, retiro y finalización no son equivalentes; no se
acredita cierre remoto.

Siguiente control: Confirmar estado nativo de Task y consumidor sucesor.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - creación Bridge
     - pendingVodSeek -> startSec
     - pendiente 0; no aplicación confirmada
   * - error vigente
     - FAILED
     - no restauración demostrada
   * - fallback
     - retiro / Timer vigente
     - puede conservar generation
   * - playing
     - pendiente >0 -> seek y 0
     - procedencia no cercada por intento
   * - stop global del cliente
     - generaciones incrementadas, STOP
     - no prueba cierre remoto

Evidencia recuperable
----------------------

* SEEK-S: ``research/worker01/inc-0017/qualification-results.json``, S1–S4, F01/F02.

* BR-B3: ``research/worker01/inc-0020/result.json``, B3, F17.

* SEM-MODEL: ``research/worker01/inc-0020/model-result.json``, efecto admitido frente a finalizado.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
