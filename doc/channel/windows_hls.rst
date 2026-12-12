T05 · WS05 · Discontinuidades en ventanas HLS
=============================================

**M-02 corregido en el ensamblador local.** Las 23 respuestas simuladas
coincidieron línea por línea con el contrato. Las cinco ventanas originales
conservan las siete apariciones previstas de las transiciones de 14.ts y 17.ts.
Falta medir el efecto en reproducción continua en Roku.

Reproducción
------------

Desde la raíz, con brs 0.45.0 de ``research/bootstrap.sh``, ejecutar
por separado los dos comandos. El primero lee el proxy de 69f16db con
Git y devuelve 1 por 20 incumplimientos en 23 casos. El segundo lee el
archivo actual y devuelve 0. Se comprobó que el registro se repite sin
variaciones. Se conserva ``--expect-fixed`` como alias del modo actual.

.. code-block:: console

   $ python3 research/windows_hls.py --historical
   $ python3 research/windows_hls.py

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

Evidencia actual
----------------

.. literalinclude:: ../../research/runs/hls_green.log
   :language: text

Caracterización histórica
-------------------------

.. literalinclude:: ../../research/runs/hls.log
   :language: text
