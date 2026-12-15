T05 · WS05 · Discontinuidades en ventanas HLS
=============================================

**M-02 corregido en el ensamblador local.** Las primeras 23 respuestas simuladas
coincidieron línea por línea con el contrato. Las cinco ventanas originales
conservan las siete apariciones previstas de las transiciones de 14.ts y 17.ts.
Falta medir el efecto en reproducción continua en Roku.

Reproducción
------------

Desde la raíz, con brs 0.45.0 cualificado mediante el lote independiente ``brs``, ejecutar
por separado los dos comandos. El primero lee el proxy de 69f16db con
Git y devuelve 1 por 20 incumplimientos en 23 casos. El segundo lee el
archivo actual y devuelve 0 para el conjunto ampliado de 31 casos. Se comprobó que el registro se repite sin
variaciones. Se conserva ``--expect-fixed`` como alias del modo actual.

.. code-block:: console

   $ python3 .agents/tools/windows_hls.py --historical
   $ python3 .agents/tools/windows_hls.py

Antes del cambio también se ejecutó el contrato original sobre 69f16db.
Fallaron cinco de cinco ventanas. El registro histórico de la caracterización
se conserva al final de esta página.

Causa y criterio de corrección
------------------------------

En ``components/Tasks/68d2f.brs``, ``IngestManifest`` trataba todas las
etiquetas EXT-X como encabezados. Tras el primer segmento descartaba
las discontinuidades y antes del primero podía fijarlas al encabezado.
Copiar siempre la etiqueta al encabezado la movería al principio de cada
lista. Copiar el contador de la última descarga también sería incorrecto
cuando la ventana local y la descargada comienzan en segmentos distintos.

Ahora ``IngestManifest`` reconoce la transición pendiente y ``AddSeg``
la aplica al bloque que se acepta después de descartar duplicados.
Cada clave guarda el contador anterior a su propia marca. Al emitir
los últimos seis segmentos, ``AccumulateAndBuild`` usa la base del primero
antes de escribir cualquier transición. Cuando sale un bloque marcado,
su transición ya está contabilizada en el siguiente. Al rebasar las 24 entradas del
historial se libera la clave más antigua junto con su contador.

El criterio sigue las secciones 4.3.2.3, 4.3.3.2, 4.3.3.3 y 6.2.2 de
`RFC 8216 <https://www.rfc-editor.org/rfc/rfc8216.html>`_.
Las secuencias locales son consecutivas. La suma de la base y las marcas
hasta un segmento retenido se mantiene entre respuestas. Si el origen
avanza más de una posición sin entregar segmentos intermedios, o si
aumenta el contador de transiciones ya retiradas, el proxy separa los
bloques con una sola marca local. Es una política de recuperación del
proxy. No reconstruye segmentos perdidos. Se conserva EXT-X-GAP cuando
viene con el segmento como extensión adicional al RFC.

Cobertura y límites
-------------------

El programa ejecuta la inicialización del historial y las funciones de
``AccumulateAndBuild`` a ``SegKey``. Un doble de ``FetchManifest`` consume
listas sintéticas. Comprueba todas las líneas, el número de lecturas
y los segmentos acumulados en cada solicitud.

* 1–15. Desplazamiento, repetición exacta, una marca en la primera posición,
  salida de ambas transiciones, base 0 a 2 y descarte al rebasar 24 bloques.
* 16–19. Historial nuevo, agotamiento sin datos, segundo origen con base 9,
  reutilización de ventana si fallan las tres lecturas y regreso de una
  respuesta atrasada entre dos actualizaciones.
* 20–23. Omisión de dos segmentos, etiqueta de hueco explícito, nombres
  no consecutivos sin pérdida real y cambio de contador del origen.
  Se probaron finales LF y CRLF.

La prueba no abre sockets ni decodifica medios. El proxy conserva el
supuesto previo de sufijos numéricos crecientes. No se validaron contadores
fuera del rango de Integer, reinicios de numeración dentro de una sesión,
rotación de claves ni mapas de inicialización. El historial nuevo simula
la inicialización y no acredita que STOP libere el socket. En un Roku
autorizado, reproducir una fuente sintética con cambios de tiempo, provocar
una pausa del origen y cambiar de canal durante la espera. Confirmar
sincronía de audio y video, ausencia de eventos tardíos y liberación
del listener. No se modificaron los tiempos de espera ni el reproductor.

Evidencia inicial de M-02
--------------------------

.. literalinclude:: ../../../research/runs/hls_green.log
   :language: text

Caracterización histórica
-------------------------

.. literalinclude:: ../../../research/runs/hls.log
   :language: text

M-04 · Identidad del segmento
------------------------------

En 9bdfecd, SegKey y Val interpretaban el sufijo del archivo como contador.
En brs, tres lecturas de alpha.ts, beta.ts y gamma.ts generaron nueve
inserciones. En el ciclo 98, 99, 0, 1 quedaron sólo dos. La comparación
por sufijo también causaba omisiones después de cambiar de origen.

Se usa la secuencia declarada y la posición del segmento en la lista
según RFC 8216, secciones 4.3.3.2 y 6.3.2. El índice de almacenamiento
es local para que dos bloques con URI repetida no se sobrescriban.
Cambiar de candidato reinicia la comparación y señala una discontinuidad
local. No se supone sincronía entre secuencias de listas diferentes.
Si falta la etiqueta aún se requiere la convención numérica anterior.
Falta probar la renovación de URLs de un mismo origen, números grandes
y reinicio de secuencia en una misma dirección.

Ejecutar python3 .agents/tools/windows_hls.py --before-identity para obtener
cinco fallos en 31 casos en 9bdfecd. El registro identity_red.log conserva
las diferencias. El ensayo actual verifica nombres opacos, respuestas
atrasadas, rotación, repetición de URI, ausencia de secuencia y cambio
al segundo candidato después de tres descargas sin datos.

.. literalinclude:: ../../../research/runs/identity_green.log


Frontera de la recuperación documentada — conciliación AS-IS
------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

La evidencia preservada de inc-0013 registra 31 ventanas correctas, nueve
escenarios actuales de restart y 14 ventanas lógicas en epochs. En el
prefijo atraso/reinicio hasta 20 s las salidas coinciden; sustituir la tarea
en ese instante también admite secuencias bajas en la historia atrasada. No
se deduce un umbral de reinicio ni se confunde el plazo de vigilancia de
Video con identidad del origen.

Queda pendiente separar el oráculo del ensamblador (bloques, secuencia,
marcas), el de admisión del callback (nodo, generación, estado) y el de
entrega física (reproducción y cierre). Las muestras existentes no acreditan
rotación de claves, mapas de inicialización, contadores extremos o
terminación del listener.

Referencia de recepción: ``XPR-TSK-ASIS-R01-02``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Conciliación residual XPR-TSK-ASIS-R01-03
-----------------------------------------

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

Cualificación sintética residual R01-04
---------------------------------------

24 parejas sintéticas de ventana y reloj iguales se mantienen indistinguibles sin testigo de procedencia y se distinguen con testigos hipotéticos distintos. Se varía orden, repetición, vacío, tiempo e identidad local. El clasificador por ventana y el umbral de 25 segundos rechazan incorrectamente al menos una historia. Las seis parejas históricas conservan cinco proyecciones iguales y una diferente; no se repite la suite.

SEM-01/SEM-02: falta vincular el testigo de procedencia a la respuesta nativa; no se afirma que exista en el protocolo.

El resultado corresponde únicamente al modelo sintético y sus oráculos.
No constituye aceptación funcional, ejecución nativa ni modificación de
interfaces o políticas. Los productos están pendientes de revisión.


Normalización y trazabilidad del modelo aislado
------------------------------------------------------

El sucesor distingue testigos de procedencia hipotéticos iguales, ausentes y cambios de ventana. Un Task local diferente no prueba otra instancia remota. El clasificador por identidad local falla en el modelo.

La regresión de casos históricos conserva sus expectativas, observaciones y
veredictos. Los nuevos casos corresponden a MODEL_ORACLE_ONLY. No acreditan
conformidad funcional, causalidad nativa ni una política aprobada.

Evidencia candidata: ``XPR-TSK-ASIS-R01-05`` (ASIS-0004),
``behavior_preservation.json`` y ``source_traceability.json`` en su
prefijo contractual.
