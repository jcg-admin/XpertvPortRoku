Conciliar ventanas Range y PTS
==============================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R04-01.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

DUR-01
~~~~~~

RunVodDur solicita bytes 0–65535 y últimos 131072, exige total igual y
rechaza ETag no vacíos contradictorios. ReadVodRange sólo admite 206,
archivo y Content-Range compatibles; ETag visible contradictorio dentro del
mapa se rechaza.

Límite: Una muestra coincidente o ETag débil/ausente no demuestra identidad
fuerte. No se presupone encabezado colapsado recuperable.

Siguiente control: Cualificar representación de cabeceras nativa y política
de entidad.

DUR-02
~~~~~~

ExtractPtsFromTs exige sincronía de tres paquetes, examina muestras válidas
del mismo PID y rechaza señales de error, scrambling y discontinuidad
visible. VodPtsSeconds descarta last<=first y resultados fuera de los
límites actuales; estima delta a 90 kHz.

Límite: El tramo intermedio no se observa; no acredita continuidad PTS, wrap
ni duración exacta.

Siguiente control: Contrastar contra referencia de presentación con tramo
intermedio, sin modificar umbrales.

DUR-03
~~~~~~

Histórico inc-0013: [90,90,0] antes y [90,0,0] tras corrección inter-
respuesta. Inc-0015: 13/13 controles visibles de encabezado; H02/H03
permiten ausencia/debilidad; H04/H12/H13 rechazan contradicción, H11 ya
colapsado no se recupera. Fixture 93 s es estimación.

Límite: Se distingue versión anterior de ReadVodRange; no atribuir todos los
casos al código previo ni identidad fuerte.

Siguiente control: Mantener casos discriminantes, medición nativa y decisión
sobre validadores reservada.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - tamaño y Range
     - 206, inicio/fin/total, tamaño observado
     - no identidad de entidad
   * - ETag
     - contradicciones visibles
     - ausente/débil/colapsado: límite
   * - PTS
     - dos extremos mismo PID, validaciones locales
     - no continuidad intermedia
   * - duración
     - delta 90 kHz, límites existentes
     - estimación no duración exacta

Evidencia recuperable
----------------------

* DUR-OLD: ``research/worker01/inc-0013/qualification.rst``, R04 y 28 regresiones.

* DUR-LOG: ``research/worker01/inc-0013/logs/duration-after.log``, regresión de duración.

* DUR-GAP: ``research/worker01/inc-0013/logs/unsampled-pts.log``, PID 256, 3600/8456400, 93 s.

* DUR-H13: ``research/worker01/inc-0015/green/header-results.json``, 13/13 cabeceras.

* DUR-LATEST: ``research/worker01/inc-0015/qualification.rst``, contradicciones, continuidad no demostrada.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
