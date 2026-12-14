Documentar transición entre variantes y regreso directo
=======================================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R05-02.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

AUD-04
~~~~~~

ApplyAudioChoice distingue native (escribe audioTrack), tsidx (preferencia
ordinal y relanza), variant (SwitchVodVariantByIndex).
SwitchVodVariantByIndex conserva CurPos bajo su condición, retira selección
y elige Bridge/directo. OnVideoState consume seek y AutoSelectSpanishAudio
respeta selección manual.

Límite: No se afirma confirmación de posición, audio ni que todas las
opciones obsoletas alcancen la UI real.

Siguiente control: Contrastar identidad del menú, pista audible y posición
después de sustitución.

AUD-05
~~~~~~

StartTsAudioProxy reemplaza nodo y conserva inventario anterior;
LaunchVodStream fija inventario invalid e índice 0, conserva preferencia si
no hay otro retiro. OnTsProxyError vigente retira Task, invalida inventario,
fija preferencia -1 y limpia selección manual antes de registrar vuelta
directa.

Límite: No generalizar la conservación observada en T8 a RetireVodSelection
que limpia preferencia. PlayUrl y STOP de arnés no demuestran efectos
finales.

Siguiente control: Conciliar política de restablecimiento y continuidad con
autoridad.

AUD-06
~~~~~~

AS01/AS02 y T8/A3 discriminan desaparición/reaparición de pistas y
sustitución de productor; F17 separa playing de resultado Bridge. Los campos
internos, elección del menú, Video y audio reproducido tienen oráculos
distintos.

Límite: No hay demostración física ni modificación de criterios de
selección.

Siguiente control: Cualificar recorrido UI real y audio/posición con
referencia sintética controlada.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - native
     - audioTrack / manualAudioSet
     - escritura de campo, no audio
   * - tsidx
     - vodTargetAudioIdx, CurPos, PlayVodUrlAt
     - intención y relanzamiento
   * - variant
     - SwitchVodVariantByIndex / retiro
     - puede cambiar productor e inventario
   * - retorno directo por error
     - OnTsProxyError
     - invalida inventario, objetivo -1, manual false
   * - playing
     - OnVideoState
     - consumo pendiente, no identidad de intento ni posición confirmada

Evidencia recuperable
----------------------

* AUD-AS: ``research/worker01/inc-0016/qualification-results.json``, AS01/AS02/AS03/AS04.

* AUD-A3: ``research/worker01/inc-0020/result.json``, A3 y B3.

* AUD-SEEK: ``research/worker01/inc-0017/qualification-results.json``, S1–S4.

* AUD-P6: ``research/worker01/inc-0018/p5-p7/result.json``, P6.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
