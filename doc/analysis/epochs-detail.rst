Vigencia de tareas y reinicios HLS
====================================

XPR-EXEC-04 · CC08, CC18 y CC19. Desde la raíz con Git, Python 3 y brs
0.45.0 ejecutar una de estas variantes según la disponibilidad local::

   python3 -B .agents/tools/epochs.py
   python3 -B .agents/tools/epochs.py --capture /tmp/xpr-hls-red.log

Procedencia de la captura
--------------------------

La segunda variante cotejó el archivo encontrado durante :doc:`/project-management/recovery-detail`
con dos reproducciones independientes del contrato de :doc:`/quality/experiments/windows-hls`.
Se identificó la huella del proxy de 69f16db en la primera línea y la
versión de brs en la segunda. Se reconstruyeron las 23 ventanas sintéticas
del arnés 4914303 en modo histórico. Esas mismas entradas son las 23
primeras de la versión en 5650277. Ambos comandos con --historical
devolvieron 1, notificaron 20 incumplimientos por stderr y generaron
en stdout los mismos 10901 bytes que la captura. Se preservan huellas y
receta. La copia original queda fuera de Git.

Se recuperó el contenido y la procedencia técnica reproducible. Sigue
sin acreditarse una única invocación original. Incluso ejecutar el arnés
ampliado con el árbol antiguo antes de confirmar 4914303 puede explicar
la misma salida. La fecha del archivo no identifica el ejecutor. La
evidencia recuperada respalda M-02 en el laboratorio. Ninguna afirmación
sobre reproducción física o sobre el servidor real depende de ella.

Qué puede distinguir el consumidor
------------------------------------

En Live, PlayLiveItem incrementa recoveryGeneration y la envía como
requestGeneration al reproductor. StartLive sustituye el nodo ManifestProxy
y le asigna liveGen. El proxy consume secuencialmente hasta tres lecturas
por candidato. Una tarea nueva comienza sin contador de origen. En una
misma tarea, una URL distinta puede causar una discontinuidad al cambiar
de productor. La generación del cliente y la identidad del nodo son locales.
El productor no entrega en estas pruebas un identificador de reinicio.

Se ensayaron 14 ventanas con un reloj de observación virtual y el
ensamblador real tomado de 68d2f.brs. Dos historias tienen exactamente
las mismas lecturas, URL, instantes y salidas hasta los 20 s. Ambas
incluyen una lectura vacía a los 10 s. Decidir un reinicio en función
exclusiva de ese prefijo produce necesariamente la misma decisión en
ambas historias. En el contrafactual, sustituir la tarea a los 20 s
acepta 3.ts y 4.ts incluso en la rama atrasada. Mantener el estado
acepta 92.ts a los 25 s en esa rama sin duplicar los segmentos previos.
La rama reiniciada conserva la ventana vieja hasta una nueva tarea, que
sí acepta 4.ts y 5.ts. No se alteró el contador por tiempo transcurrido.

Vigencia ante eventos tardíos
-----------------------------

El control de generación dejaba pasar notificaciones de nodos retirados
en la misma generación. OnPlayerState detiene y elimina watchTimer al
recibir playing, pero OnRecoveryWatch también admite el estado PLAYING.
Un aviso de arranque ya encolado podía solicitar recuperación al llegar
después de playing. Una nueva vigilancia de buffering puede compartir
la generación de la anterior. El arranque usa 15 s, buffering 20 s y la
transición 50 ms. Sólo en pantalla completa y con reproductor visible
RecoveryQueue puede programar esa transición. Se intenta una vez el
canal que ya reproducía antes de elegir otro elegible.

OnRecoveryWatch, OnRecoveryTransition, OnProxyReady y OnProxyError ahora
requieren un propietario activo idéntico al emisor y verifican también la
generación. Se ejecutaron los cuatro callbacks en brs con eventos, nodos y
efectos de salida simulados. Cada fila es un escenario independiente con
tiempo de entrega lógico en ms. Incluye ambos órdenes de llegada al límite
de 15 s. Las columnas registran observador, estado, propietario, emisor,
generación recibida, instante y acción. Cero significa ausencia de nodo.
Siete eventos obsoletos generaron acciones antes del cambio. Ninguno lo
hizo después. Se mantuvieron las acciones positivas.

Falta medir la entrega efectiva de callbacks de SceneGraph, la continuidad
del decodificador y el tiempo de recuperación en un televisor autorizado.
El arnés no emula la planificación del sistema operativo.

.. literalinclude:: ../../research/runs/exec04/epochs.log
   :language: text

Incremento Worker-01
--------------------

La secuencia observable de URL, segmento 90/91, silencio y segmento 1/2
admite dos historias latentes: reinicio y respuesta atrasada. Una decisión
basada exclusivamente en ese prefijo es idéntica en ambas historias.
El control independiente no sustituye las 46 ventanas históricas; no se
incorporó ningún umbral ni modificación del ensamblador.


Caracterización local integrada (coord-0036)
--------------------------------------------

En la prueba con transferencias controladas se conserva la ventana durante la indisponibilidad de ambos orígenes. El cambio a reserva y el regreso generan una discontinuidad cada uno. Las cabeceras del origen cambian con la selección.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.
