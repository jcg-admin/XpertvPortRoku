# C06: continuidad de Video, Ajustes y reintentos

Una notificación playing contradictoria no consume el salto de VOD ni
oculta la carga vigente. Se mantiene el tratamiento anterior cuando el
estado actual no está disponible. Pausa, buffering y estados terminales
leen una sola captura del estado, con sus criterios previos intactos.
Esto no identifica eventos obsoletos si el estado actual coincide.

La sincronización de SRT usa la posición fraccionaria al ajustar con el
control remoto. El progreso y avance conservan su ruta anterior; no
se altera el selector de pistas.

Salir de Ajustes retira el dueño de la prueba de Puente antes de STOP;
un resultado de cuando estaba oculto no da una confirmación al volver.
El botón Probar sigue disponible. El reintento de Portal sólo usa el
temporizador vigente, lo consume una vez y no sustituye una renovación
en curso. Los dobles no abren conexiones ni ejecutan OTA.

El primer replay obtuvo 354 PASS: ocho controles positivos simulaban
playing pero no actualizaban el campo del nodo. Se agregó el campo en
las transiciones positivas, sin retirar aserciones. El cierre final de
362 casos es idéntico al del corte previo. Las nuevas pruebas dirigidas
quedan separadas. El inventario conserva 51 rutas Python: el siguiente
traslado del watchdog se mantiene en laboratorio y no se contabiliza.

No se alteró Desktop, BLD07, la referencia física ni el libro operativo.
