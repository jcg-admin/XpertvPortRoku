Continuidad residual AS-IS: R05
===============================

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R05-03``.

La identidad de pista entre productores no se obtiene de un único campo. Desktop recodifica y ordena sus pistas; Roku selecciona/señaliza PMT. Se preservan las identidades y límites de ambas revisiones, sin afirmar equivalencia audible.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Inventario desconocido/retendido/vacío (AUD-01, AUD-02, AUD-03, D03-F02, D03-F03)
     - A3 count -1, 2 retenido, 0 vacío; [] con índice 0 rechazado y -1 admitido. PMT no es transcodificación; Desktop sondea y recodifica.
     - Distinguir inventario observado y propietario, índice y publicación; no usar fallback de metadatos para [] como si fuera invalid.
     - Confirmar fuente vigente y señalización entregada, no sólo menú.
   * - PID/ordinal e idioma repetidos (AUD-02, AUD-03, AUD-06, D03-F04, D03-F05)
     - T6 reordena y cambia PID 258 a 257 con ordinal 1; A3 PID 257/ordinal 1 reutilizado con etiqueta replacement. Desktop registra seis pistas spa,spa,eng,und,fra,por con seis PID y frecuencias distintas.
     - Identificar pista dentro del inventario y comparar procedencia entre productores; igualdad de PID/idioma/ordinal no prueba equivalencia.
     - Identidad de pista entre productores y prueba audible separada; datos Desktop históricos no son ejecución Roku.
   * - Elección manual (AUD-04, AUD-06, D03-F02, D03-F05)
     - native escribe audioTrack; tsidx fija ordinal y relanza, variant sustituye; Desktop ordena mapeo por idioma/ordinal y usa fallback -map 0:a?.
     - Registrar preferencia manual, selección solicitada, índice publicado y efecto solicitado; distinguir mapa FFmpeg de selector Roku.
     - Correlación entre fuente, mapeo, salida y audio efectivamente reproducido, sin política nueva.
   * - Retorno directo y reaparición (AUD-05, AUD-06, D03-F03, D03-F04)
     - A3 reaparición 2 pistas e índice 1; LaunchVodStream vuelve a invalid/índice 0 conservando target 1. P6 error vigente limpia target a -1 y manual false; RetireVodSelection también limpia target.
     - Distinguir sustitución directa de StartTsAudioProxy, lanzamiento y error; estado de menú no acredita audio audible.
     - Origen del callback y confirmación del decoder; no generalizar conservación de preferencia a todos los retiros.

Sin FFmpeg nuevo, sin Roku/Windows físicos. El original del fixture Desktop no se encuentra en este contexto: se conserva la referencia y hash de D03-F04, no se declara verificación de sus bytes.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.
