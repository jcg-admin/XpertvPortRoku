Catálogo y renovación de sesión
===============================

WS02, WS08 y WS13 reproducen F-01 y F-02 del informe histórico de flujos.
La comparación usa la revisión 69f16dbf8b92c69e951904a8552827864980c98d
y el árbol local. Desde la raíz, con brs 0.45.0 instalado, ejecutar
``python3 .agents/tools/catalog.py``. La salida conservada está en
``research/runs/catalog.log``. Se verifican nueve casos por versión.

F-01 · Página omitida
---------------------

En ``components/17c82.brs``, ``MaybeLoadMoreVod`` adelantaba el contador
antes de recibir la lista. Con una página cargada y falla en la segunda,
la secuencia de solicitudes era 1, 2, 3, 4. Se reprodujo con error de
transporte, respuesta inválida y tarea no disponible. Las listas sintéticas
se entregan por orden de respuesta, de modo que la aserción relevante para
el salto es la secuencia de solicitudes.

``LoadVodPage`` registra la página pendiente. ``OnVodPageResp`` confirma
el contador solo con una lista válida de la tarea activa. El siguiente
intento elegible pide de nuevo la misma página. Se obtuvo 1, 2, 2, 3 en
los tres escenarios y una sola copia de cada elemento. Una respuesta
atrasada de otra tarea agregaba el elemento 99 y ahora se descarta.
Revertir el contador en cada ruta de error requeriría mantener sincronizadas
todas las salidas de falla. La confirmación tiene un solo punto de escritura.

F-02 · Recuperación de categorías
---------------------------------

Antes, ``OnStart`` omitía toda carga posterior al primer inicio.
``source/a7f19.brs`` permite a ``Api_ParseOp`` indicar mediante un parámetro
opcional cuándo solicitó renovación. ``OnCategoriesResp`` recuerda el
fallo de la primera consulta de TV en vivo. En ``components/29bd4.brs``,
``OnRenewActive`` marca ``sessionRenewed`` en ``HomeScreen.xml`` antes de
volver a iniciar una pantalla ya abierta. Así se distingue el cierre del
diagnóstico de una renovación. La carga se repite una vez si sigue
vigente la sección. Repetir todo el arranque podría cambiar el foco
y abrir otro canal.

La consulta inicial más el reintento suman dos llamadas aun con otro
rechazo. Cambiar de sección, cerrar el diagnóstico o recibir un error
ordinario dejan el contador en una. La política de renovación de la escena
es independiente de este límite de consultas.

Límites y prueba física
-----------------------

Se ejecutan funciones extraídas de HomeScreen y del analizador de respuestas.
Los eventos, la identidad de los nodos, la decisión de caducidad, la señal
de renovación, el transporte y el dibujo se simulan. En Roku, usar un portal
de prueba autorizado para interrumpir la segunda página y rechazar la primera
consulta de categorías. Verificar el orden de solicitudes, la entrega de
``sessionRenewed`` antes de ``start``, la conservación del foco y la ausencia
de cambios tardíos al navegar a otra sección.
