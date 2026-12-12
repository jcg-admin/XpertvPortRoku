T05 · Discontinuidades en ventanas HLS
=========================================

**M-02 se reprodujo en cinco ventanas.** El proxy conservó los segmentos
y evitó duplicados al repetir una ventana completa. Perdió las siete
apariciones esperadas de dos transiciones distintas. No se evaluó el
efecto en audio o video de un Roku.

Método
------

Desde la raíz del repositorio, con brs 0.45.0 instalado por
``research/bootstrap.sh``, ejecutar por separado los siguientes comandos.

.. code-block:: console

   $ python3 research/windows_hls.py
   $ python3 research/windows_hls.py --expect-fixed

El primero terminó con código 0 y una segunda ejecución produjo un registro
idéntico. Comprueba la firma del defecto. El segundo terminó con código 1
porque las cinco ventanas incumplieron el contrato. Exige una marca
``#EXT-X-DISCONTINUITY`` antes del bloque ``#EXTINF`` de cada segmento 14.ts
y 17.ts presente, en su posición exacta y sin duplicados.

La prueba extrae la inicialización del historial y las funciones desde
``AccumulateAndBuild`` hasta ``SegKey`` de ``components/Tasks/68d2f.brs``
(líneas 47–52 y 84–193 en 46c58e8). En lugar de abrir conexiones,
``FetchManifest`` devuelve tres veces por ventana la misma lista local.
Se mantiene el historial entre llamadas. Las ventanas 2 y 3 son idénticas.
El programa compara línea por línea la respuesta del proxy, el número
de lecturas y el tamaño acumulado del historial.

Resultados y seguimiento
------------------------

La secuencia local avanzó de 0 a 3 sin avanzar en la repetición. El historial
creció de seis a nueve segmentos únicos. En ``IngestManifest`` (141–144)
la rama de etiquetas que empiezan con ``#EXT-X-`` deja de agregarlas
al encabezado al encontrar el primer segmento y tampoco las pasa al bloque
pendiente. Para corregirlo, asociar la marca al siguiente segmento y exigir
que pase ``--expect-fixed``. Queda por comprobar el desplazamiento al salir
una transición de la ventana y la reproducción en equipo autorizado.

Registro de la caracterización en ``research/runs/hls.log``

.. literalinclude:: ../../research/runs/hls.log
   :language: text
