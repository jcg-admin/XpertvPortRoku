Conciliar inventario y selección de pistas
==========================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R05-01.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

AUD-01
~~~~~~

GetAudioChoices filtra IDs nativos vacíos/duplicados y puede usar Track,
TrackName, Id. La proyección del menú por idioma y ordinal no certifica
identidad de pista. Para TS el fallback de metadatos sólo se construye si el
inventario es invalid; [] no equivale a desconocido.

Límite: Un ID nativo o PID puede reutilizarse; menú/auto-selección no
prueban audio reproducido.

Siguiente control: Adjudicar identidad y preferencia entre productores.

AUD-02
~~~~~~

OnTsProxyTracks cerca nodo y generation, compara JSON con campo actual, lee
índice y vuelve a leer JSON, admite -1 o índice dentro del arreglo. T6/A2
registra mismo ordinal con PID diferente; T8/A3 distingue PID reutilizado,
etiqueta distinta, inventario retenido, no seleccionado y vacío.

Límite: No demuestra atomicidad, identidad audible ni deduplicación por
igualdad.

Siguiente control: Proponer estado explícito de procedencia del inventario y
criterio de coherencia para Coordinación.

AUD-03
~~~~~~

PatchPmtPacket publica primera PMT con cero/una pista y cambios de
JSON/índice; índice -1 si vacío y 0 con una pista. El valor solicitado
targetAudioIdx permanece distinto de selectedAudioIdx; las etiquetas pueden
proceder de metadatos de variante cuando idioma vacío/und.

Límite: La primera publicación y el procesamiento no prueban entrega ni
selección audible.

Siguiente control: Conciliar continuidad de pista y supresión de publicación
sin identidad universal.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - UNKNOWN
     - invalid
     - pueden aparecer metadatos provisionales
   * - RETAINED
     - arreglo anterior
     - nuevo propietario aún sin publicación
   * - EMPTY
     - [] e índice -1
     - observación válida sin pista
   * - NONEMPTY_UNSELECTED
     - arreglo no vacío e índice -1
     - sin selección observada
   * - SELECTED
     - arreglo e índice válido
     - PID/idioma/ordinal relativos al productor
   * - preferencia
     - vodTargetAudioIdx
     - independiente del índice observado

Evidencia recuperable
----------------------

* AUD-AS: ``research/worker01/inc-0016/qualification-results.json``, AS01–AS04, AT05.

* AUD-PMT: ``research/worker01/inc-0015/qualification.rst``, primera PMT cero/una pista y CRC.

* AUD-T6: ``research/worker01/inc-0019/result.json``, T6/A2; F15.

* AUD-T7: ``research/worker01/inc-0019/result.json``, T7; F16.

* AUD-A3: ``research/worker01/inc-0020/result.json``, T8/A3; F18.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
