Conciliar señales de reinicio/atraso en HLS
===========================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R01-01.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

HLS-01
~~~~~~

RunProxy crea historial por Task. AccumulateAndBuild prueba hasta tres
lecturas por candidato; una lista no vacía activa gotAny aunque no inserte
un segmento. Mantiene hasta 24 bloques y sirve los últimos seis. La ausencia
de datos puede conservar una ventana existente.

Límite: Lecturas, retención y ventana son límites del ensamblador; no son
duración garantizada ni prueba de origen vivo.

Siguiente control: Medir entrega y cadencia real únicamente en plataforma
autorizada.

HLS-02
~~~~~~

En el mismo origen AddSeg rechaza secuencias que no avanzan (o contador
numérico no creciente si no existe secuencia). IngestManifest reinicia los
contadores ante cambio de origen y conserva encabezados si no hubo
inserción. Cambio de origen, marca, salto o discontinuidad retirada pueden
separar bloques; no se reconstruye un segmento omitido.

Límite: URL, secuencia y encabezado no identifican de modo universal una
instancia del origen.

Siguiente control: Conservar explícitamente la indistinguibilidad de atraso
y reinicio.

HLS-03
~~~~~~

El consumidor VideoPlayer StartLive asigna liveGen a ManifestProxy;
OnProxyReady/OnProxyError comprueban nodo y generación. Ready admite PlayUrl
local; error permite volver a URL directa.

Límite: No demuestra inicio de reproducción o término nativo de la tarea.

Siguiente control: Medir causalidad de eventos en SceneGraph.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
     - Límite
   * - lectura vacía
     - FetchManifest / gotAny
     - conservar bloques existentes; fallback de candidato si ninguno aporta cuerpo
     - ausencia de evidencia, no muerte
   * - lista no vacía sin segmentos aceptados
     - IngestManifest
     - no actualizar plantilla
     - no acredita avance
   * - secuencia baja, mismo origen
     - AddSeg
     - no insertar
     - atraso o reinicio indistinguibles
   * - cambio de origen
     - IngestManifest / AddSeg
     - reinicio de contadores y marca local si aplica
     - no identidad de instancia
   * - ventana servida
     - AccumulateAndBuild / ServeOne
     - 6 recientes, historial 24
     - no entrega ni decodificación

Evidencia recuperable
----------------------

* HLS-W31: ``research/worker01/inc-0013/logs/windows-hls.log``, 31 ventanas; cierre «31 ventanas correctas».

* HLS-EPOCH: ``research/worker01/inc-0013/logs/epochs.log``, 14 ventanas lógicas y callbacks actuales.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
