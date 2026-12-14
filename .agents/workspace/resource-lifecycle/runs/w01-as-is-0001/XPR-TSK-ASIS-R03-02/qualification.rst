Identificar límites de señalización y transporte
================================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R03-02.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

TS-04
~~~~~

ServeClient ajusta inicio de Range a múltiplo de 188, valida la forma de
rango y exige inicio compatible en 206. Si no es 206 restablece skipBytes.
ReadUpstreamHeaders limita lectura de cabecera y rechaza transfer-encoding.
Las redirecciones reconocidas se siguen sólo a http://, hasta tres
iteraciones; cabeceras heredadas se agregan si hostHeader coincide con
origen, excluyendo host/range/connection.

Límite: No certifica integridad HTTP general, HTTPS, DNS ni seguridad
integral.

Siguiente control: Contrastar respuestas parciales, redirección y
conservación de cabeceras en medio autorizado; no cambiar protocolo.

TS-05
~~~~~

ScanAndPatchChunk y PatchPmtPacket procesan paquetes completos y validan
estructura/CRC de PMT; si sección no cabe en paquete no se publica un
inventario parcial. Selección de PMT conserva no-audio y audio elegido; el
reporte de lista/índice puede publicarse antes del envío y suprime igualdad
consecutiva.

Límite: No acredita analizador MPEG completo, continuidad de contadores ni
audio efectivo.

Siguiente control: Oráculo nativo de integridad de paquetes, continuidad y
bytes recibidos.

TS-06
~~~~~

P1/P2 consumen 188/1128 y el doble acepta 0/564; P4 consume 564 en los tres
caminos y acepta 188/188/564, con error vacío. El segundo inventario P2 ya
es visible al rechazar segundo envío.

Límite: Aceptación por doble no acredita entrega de red; error vacío no
indica éxito general.

Siguiente control: Correlacionar bytes procesados, aceptación, entrega y
notificación en fronteras distintas.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - HTTP / Range
     - inicio y longitud de skip
     - no validación universal HTTP
   * - HTTPS
     - rechazado por ruta TS local
     - no probar TLS desde dobles
   * - redirección
     - sólo http://; hostHeader igual para heredadas
     - no prueba DNS ni identidad de servicio
   * - PMT
     - estructura, CRC y publicación
     - no acredita continuidad TS global
   * - consumo/aceptación
     - P1/P2/P4
     - no entrega ni notificación causal

Evidencia recuperable
----------------------

* TS-BASE: ``research/worker01/inc-0016/qualification-results.json``, AS/AT y CRC, transporte simulado.

* TS-OLD: ``research/worker01/inc-0017/qualification-results.json``, P1/P2.

* TS-P4: ``research/worker01/inc-0018/p4/result.json``, P4.

* TS-F16: ``research/worker01/inc-0019/result.json``, T7, publicación PMT.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
