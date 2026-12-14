Documentar temporales y cancelación de duración
===============================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R04-02.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

DUR-04
~~~~~~

FetchVodRange crea transferencia, temporal por identidad y puerto; reemplaza
Range heredado, ejecuta ReadVodRange y llama DeleteFile al retorno.
ReadVodRange solicita AsyncCancel al agotar espera o detectar cancelled
después de wait; salida normal y rechazos tempranos no prueban borrado.

Límite: DeleteFile sin comprobar éxito; no se demuestra limpieza si STOP
interrumpe ejecución ni cota de escritura antes de 206.

Siguiente control: Medir temporales, cancelación de transferencia y cleanup
en plataforma autorizada.

DUR-05
~~~~~~

StartVodDurTask retira anterior, crea nodo con generation, URL/cabeceras y
observa duration. StopVodDurTask desobserva, marca cancelled, solicita STOP
y limpia referencia. OnVodDurDone requiere nodo y generation vigentes, y
duración >60 para actualizar estado.

Límite: La exclusión de callback retirado no garantiza terminación física o
borrado.

Siguiente control: Separar finalización de transferencia, recurso temporal y
efecto de UI.

DUR-06
~~~~~~

H08 cancelación antes de admisión rechaza la muestra con una llamada
AsyncCancel en el doble; H06/H10 rechazan 200 y tamaño excesivo después de
la respuesta. El tamaño máximo observado del archivo no limita bytes
escritos antes de recibir el evento.

Límite: No se mide disco o socket real ni detención forzada.

Siguiente control: Proponer control con recurso inicial, solicitud de
cancelación y comprobación independiente de ausencia de temporal.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - Task
     - StartVodDurTask
     - generation y nodo
   * - transferencia y temporal
     - FetchVodRange
     - adquisición local y DeleteFile al retorno
   * - cancelación
     - ReadVodRange/StopVodDurTask
     - AsyncCancel/STOP solicitado
   * - resultado
     - OnVodDurDone
     - admisión nodo/generación; dur>60
   * - cierre
     - plataforma nativa
     - pendiente, no inferido

Evidencia recuperable
----------------------

* DUR-H13: ``research/worker01/inc-0015/green/header-results.json``, H06, H08, H10.

* DUR-OLD: ``research/worker01/inc-0013/qualification.rst``, R04: no cancelación física.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
