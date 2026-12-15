Continuidad residual AS-IS: R01
===============================

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R01-03``.

El prefijo común impide clasificar de forma universal atraso y reinicio. A los 25 s se separan las trazas concretas, no se obtiene un umbral. La señal mínima candidata es procedencia/identidad de instancia vinculada a la observación; no existe evidencia de que el origen la exponga.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Atraso frente a reinicio, 0/5/10/15/20 s (HLS-01, HLS-04)
     - Ambas historias exponen 90.ts/91.ts; lectura vacía a 10 s (HLS-EPOCH).
     - Distinguir sólo si aparece evidencia adicional causal de instancia; ninguna de las cinco parejas basta.
     - Identificador de instancia correlacionado con la respuesta, no sólo URL/secuencia.
   * - Atraso frente a reinicio, 25 s (HLS-02, HLS-04)
     - Atraso añade 92.ts; reinicio conserva 90.ts/91.ts.
     - Discrimina estas dos trazas lógicas por inserción nueva, no todas las historias posibles.
     - Secuencia y procedencia de respuesta, confirmación independiente de renovación.
   * - Sustituir Task a 20 s frente a origen reiniciado (HLS-04)
     - La rama atrasada admite 3.ts/4.ts tras sustitución (umbral del arnés); nueva tarea a 25 s admite 4.ts/5.ts.
     - Separar identidad del Task local de identidad remota; no inferir reinicio por secuencia baja admitida.
     - Identidad explícita de la instancia de origen y vínculo con generación local.
   * - Sin datos frente a manifiesto sin nuevos segmentos (HLS-01, HLS-02, HLS-06)
     - restart actual: retroceso, sin datos, sin segmentos y atrasada conservan 3/2; intercalada/continuidad 3/3.
     - Comparar resultado FetchManifest, número de inserciones y retención de ventana por separado.
     - Traza por lectura, respuesta, candidato, inserción; no inferir vida del origen de una ventana.
   * - Callback vigente frente a retirado (HLS-03, HLS-05)
     - epochs actual: Ready 6/5/7 sin efecto y 6/6/7 proxy; Error 6/6/7 direct, Error IDLE sin efecto.
     - Oráculo del callback: identidad, generación, estado y efecto solicitado; no oráculo de entrega.
     - Evento nativo y confirmación de reproducción independientes.

Sin nuevas ejecuciones: la suite histórica ya contiene las parejas. La evidencia nativa de origen y de entrega permanece pendiente.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.
