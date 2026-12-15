Continuidad residual AS-IS: R04
===============================

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R04-03``.

La diferencia histórica de ReadVodRange está delimitada por rutina y hash. La admisión de dos muestras no prueba identidad fuerte ni continuidad intermedia; el límite de tamaño observado no es una cota previa de escritura. 93 s es una estimación histórica.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - ReadVodRange histórico frente al actual (DUR-01, DUR-03)
     - Diferencia única: etagSeen y comparación de valores contradictorios visibles de claves case-insensitive; antes se retenía el último encontrado. H04/H12/H13 rechazan contradicción, H05 admite igualdad; H11 no recupera colapso previo.
     - Comparar bytes de rutina histórica/actual y aceptación de mapa visible; no inferir encabezados ocultos.
     - Identidad fuerte de entidad sólo con validador y correlación adecuados; no cambiar protocolo.
   * - Cambio de entidad entre muestras (DUR-01, DUR-03)
     - RunVodDur exige total igual y ETag no vacíos iguales; H02/H03 permiten ausencia/debilidad. Primera muestra 0..65535; final últimos 131072.
     - Oráculo de admisión de muestras: 206, inicio/fin/tamaño/total, contradicción visible; distinguir entidad efectiva.
     - Respuesta con total igual, validador ausente/débil y contenido cambiado: no deducir identidad.
   * - Discontinuidad PTS no muestreada (DUR-02, DUR-03)
     - Fixture histórico PID 256, 3600/8456400; delta entero 93 s. VodPtsSeconds descarta last<=first y <=60 o >=43200; ExtractPtsFromTs examina muestras.
     - Comprobar resultado de estimación y discontinuidad visible por separado. Dos historias con mismos extremos pueden diferir en medio.
     - Tramo intermedio o referencia temporal independiente; nunca duración exacta por extremos.
   * - Cancelación y temporal (DUR-04, DUR-05, DUR-06)
     - H08 rechaza con una AsyncCancel; FetchVodRange llama DeleteFile al retorno sin comprobar resultado; STOP retira referencia y cerca callback.
     - Registrar solicitud cancelación, retorno, intento y resultado de borrado, ausencia posterior del archivo; oráculos separados.
     - Doble de filesystem con borrado fallido y terminal interrumpido, sin archivos reales de producción; confirmación nativa pendiente.

No se repiten H01–H13 ni se ejecutan transferencias. Se propone validar oráculos de cancelación/borrado en arnés sin efectos externos.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.
