Audio bilingüe y selección de variantes
========================================

WS06 y WS09 · T07. En la revisión 69f16db, la transcodificación del
puente y la selección automática de VideoPlayer afectan el idioma en
etapas distintas. Para reproducir desde la raíz se requiere FFmpeg
con libx264, FFprobe, brs y el historial de Git.

.. code-block:: bash

   python3 .agents/tools/audio.py

D-03 · Pérdida durante la transcodificación
--------------------------------------------

Se crearon dos MPEG-TS sintéticos de cinco segundos a 24 cuadros por
segundo con video H.264 y dos pistas AAC. El tono de 440 Hz representa
inglés y el de 880 Hz español. Se intercambió el orden manteniendo las
etiquetas de idioma. FFprobe identificó dos PID de audio diferentes
en ambas entradas. La prueba toma de **installer/XuperTvBridge.cs**,
LaunchTranscode (433–455), la rama libx264, el mapeo y los parámetros
de salida HLS. Sustituye las rutas por archivos temporales y omite los
argumentos exclusivos de transporte HTTP.

* Inglés primero. En los tres segmentos quedó una pista AAC y el intervalo
  medido en la lista HLS contenía 440 Hz.
* Español primero. En los tres segmentos quedó una pista AAC y se
  midieron 880 Hz. La selección sigue el orden de origen.
* La opción **-map 0:a:0?** selecciona únicamente el primer flujo de
  audio si existe. AutoSelectSpanishAudio no puede recuperar en una
  pista nativa el audio descartado antes de construir el manifiesto.

La frecuencia se estima por cruces ascendentes de cero durante un segundo
a partir de 0.5 s, con tolerancia de tres cruces. No se midió sincronía
audiovisual en un televisor. La reproducción de D-03 cubre la invocación
de FFmpeg reconstruida, sin ejecutar los formularios ni probar aceleración
por hardware. La diferencia con los métodos disponibles en el ejecutable
está descrita en :doc:`/quality/desktop-check`. Falta verificar las dos pistas y
su elección en Windows antes de atribuir D-03 al binario.

Selección del canal
-------------------

El ensayo extrae seis funciones y subrutinas reales del canal. La dirección
del puente y el identificador activo son dobles de prueba. El objeto de
video es una estructura local, sin notificaciones automáticas del sistema.
Las entradas a VodVariantScore mantienen audio español, sin penalización
de contenedor y con hardware AVC sin HEVC. Menor puntaje indica preferencia.

.. list-table::
   :header-rows: 1

   * - Variante
     - Puntaje observado
   * - AVC 1080
     - 50
   * - AVC 720
     - 200
   * - HEVC 1080 sin puente
     - 20050
   * - HEVC 1080 con puente configurado
     - 350

Los puntajes se calculan antes de cualquier conexión. La configuración
del puente es suficiente para reducir la penalización. Queda pendiente
comprobar disponibilidad y recuperación de la reproducción en Roku.

Correcciones y regresión
------------------------

OnAvailableAudioTracks invoca AutoSelectSpanishAudio en
**components/5ac93.brs**. El ensayo mantuvo una selección manual en inglés
y eligió la segunda pista en español cuando las dos estuvieron disponibles
desde el inicio. Se comparan once salidas por revisión.

* A-01 · La primera lista contiene sólo inglés o inglés y francés.
  Al agregar español, la bandera autoAudioPicked impedía reevaluar
  la lista. Se difiere la marca hasta contar con un candidato válido.
  Ambas secuencias pasan de pista 1 a pista 2 después del cambio.
  Se preserva la elección manual. La entrega progresiva de pistas
  sigue pendiente de observación en un Roku.
* A-02 · El nombre «American English» obtuvo prioridad cero porque
  AudioTokenPenalty buscaba la subcadena «america». El mínimo entre
  la prioridad del idioma y del nombre superó al español genérico
  de prioridad 50. Ahora se exige una referencia explícita a la región
  latinoamericana en esa rama. El reproductor mantiene la pista
  española. Las etiquetas Latino y es-419 siguen dando prioridad cero.

Conservar los dos órdenes del audio y las listas progresivas como
regresión. Así se distinguen pistas descartadas por el puente de
decisiones del reproductor.

.. literalinclude:: ../../research/runs/audio.log
   :language: text

D-03 · Corrección en la fuente
-------------------------------

La salida usa ahora **-map 0:a?** para conservar cada pista disponible
en el mismo transporte MPEG-TS. La lista y el directorio conservan sus
rutas. No se introdujeron variantes HLS independientes. El ensayo compara
la rama libx264 de 69f16db con la fuente actual en ambos órdenes de idioma,
una pista y video sin audio. En cada ejecución se produjeron tres segmentos.
Las dos frecuencias y ambos idiomas sobrevivieron en las dos entradas
bilingües. El mapeo de todas las pistas aumenta el costo por pista.
Queda medir el consumo y la selección real en Roku y el puente Windows.


Inventario, procedencia y preferencia Roku — conciliación AS-IS
---------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

GetAudioChoices distingue inventario TS desconocido (invalid, puede recurrir
a metadatos provisionales) de inventario observado vacío. OnTsProxyTracks
exige nodo y generación vigentes, concordancia JSON y rango del índice, pero
las lecturas separadas no son una transacción. F15–F18 muestran que el
ordinal, PID, idioma, etiqueta y propietario pueden variar
independientemente. Un índice -1 puede significar inventario vacío o no
vacío sin selección; la preferencia solicitada no equivale al índice
observado.

PatchPmtPacket publica la primera PMT válida incluso con cero o una pista;
suprime la repetición consecutiva de JSON e índice. T7 registra cuatro
publicaciones de cinco observaciones; T8/A3 permite PID 257 reutilizado con
etiqueta distinta por otro productor. No se acredita continuidad audible ni
una identidad universal por PID, idioma u ordinal.

Referencia de recepción: ``XPR-TSK-ASIS-R05-01``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Observación documental XPR-TSK-ASIS-D03-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Mantener seis pistas del ensayo inc-0001: spa, spa, eng, und, fra, por; frecuencia y PID prueban identidad del fixture, no reproducción Roku. El mapeo de cuatro grupos omitió dos pistas.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D03-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Conciliación residual XPR-TSK-ASIS-R05-03
-----------------------------------------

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

Cualificación sintética residual R05-04
---------------------------------------

El doble diferencia inventario desconocido, retenido, vacío, no seleccionado y seleccionado. PID reutilizado por B, ordinal reordenado e idiomas iguales no acreditan identidad entre productores. La preferencia manual cambia sin selección confirmada y se conserva al retorno directo, que invalida inventario. El registro Desktop autenticado contiene seis salidas y seis PID distintos, dos con idioma spa; el modelo no observa audio audible.

SEM-03/SEM-04: requiere identidad causal de pista, señalización PMT y salida audible; no se recuperó medio ni se ejecutó FFmpeg o C#.

El resultado corresponde únicamente al modelo sintético y sus oráculos.
No constituye aceptación funcional, ejecución nativa ni modificación de
interfaces o políticas. Los productos están pendientes de revisión.


Normalización y trazabilidad del modelo aislado
------------------------------------------------------

El modelo conserva el inventario retenido al recibir un evento de A retirado. Distingue desconocido de vacío y preferencia 2 de selección confirmada. El registro histórico Desktop no acredita equivalencia audible.

La regresión de casos históricos conserva sus expectativas, observaciones y
veredictos. Los nuevos casos corresponden a MODEL_ORACLE_ONLY. No acreditan
conformidad funcional, causalidad nativa ni una política aprobada.

Evidencia candidata: ``XPR-TSK-ASIS-R05-05`` (ASIS-0004),
``behavior_preservation.json`` y ``source_traceability.json`` en su
prefijo contractual.
