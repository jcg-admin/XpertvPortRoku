B-01 y la resolución de nombres
===============================

VideoPlayer.xml:40 importa source/a7f19.brs, donde la primera línea declara
Q. BrightScript no distingue mayúsculas en identificadores. En 5ac93.brs
las dos asignaciones a q comparten ese nombre con una función visible.
Son variables de altura y etiqueta de calidad, no de búsqueda. El diagnóstico
BS1104 señala una colisión real de nombres. No se demostró un fallo de
ejecución en Roku.

Se sustituyó q por qualityText en VodTrackHeight y VodVariantLabel sin
modificar expresiones, textos ni configuración. bsc 0.73.9 dejó de emitir
los dos diagnósticos. El intérprete brs aisló seis funciones con once casos
por revisión, incluyendo UHD, HD, prioridades, etiquetas vacías y audio.
La prueba aísla los cálculos. La resolución de nombres del componente
completo se comprueba por separado con bsc.

En la base, brs 0.45.0 rechazó el retorno Integer de VodTrackNumber
declarada Float para una altura entera. La prueba usa metadatos decimales
y verifica el truncamiento. Este límite del ensayo deja abierta T04.
En futuras correcciones, comprobar los scripts importados y conservar una
prueba de salida independiente de la validación estática.

L03 · Pruebas de recuperación
-------------------------------

Una respuesta tardía sólo debe modificar el estado de la operación que
la solicitó. En catálogo y subtítulos verificar primero el nodo de origen.
En el puente, cancelar la sesión y comprobar que un callback antiguo no
pueda terminar el proceso nuevo. Simular las dos órdenes de respuesta y
la cancelación durante la espera. Conservar la prueba de la revisión
anterior junto al resultado corregido.

Para trabajos paralelos asignar cada archivo a un responsable o acordar
los métodos compartidos. Antes de publicar, probar el árbol que se va a
enviar y repetir el conjunto tras conciliar los lotes. Mantener separados
los códigos de diferencias históricas, bloqueos y regresiones.

Reproducción de artefactos
--------------------------

Comparar título visible, versión CLR y recurso durante la construcción.
Una versión correcta en PE dejó pasar una etiqueta v47. Conservar el SHA
de entrada en una revisión anterior a la evidencia. Recompilar las
fuentes antiguas y actuales con las mismas opciones y cotejar ambas con
la distribución. Probar la recuperación contra huellas publicadas.

Ensayos de recursos y recuperación
------------------------------------

Contrastar los descriptores retenidos con un control sin hijos antes de
atribuirlos a FFmpeg. Separar los conteos de respuestas y cierres. Un
resultado nulo correcto ocultaba una respuesta HTTP viva. Probar plazos
con un hijo lento y con diagnósticos que excedan la capacidad del canal.

La recuperación de métodos requiere conservar el conjunto de referencias.
Comprobar el mismo token junto con la identidad de ensamblado, firma y
huella del cuerpo. Para detectar la pérdida de una actividad comparar con
un ancestro además de comprobar los manifiestos presentes.

Propiedad en operaciones diferidas
------------------------------------

Validar al aplicar el resultado, además de validar al iniciar la tarea.
Una generación puede seguir vigente aunque cambie el nodo. Tras una
lectura bloqueante volver a cotejar identificador y propietario sin
mantener el monitor durante el envío. Ensayar dos entregas invertidas
de la misma versión y una elección manual entre ambas. Conservar un
control positivo para evitar resolver la carrera descartando toda salida.

XPR-EXEC-05
------------

Una identidad PE nueva puede ocultar los mismos cuerpos con un recurso
distinto. Separar identidad de archivo, contrato del recurso y pruebas por
método evitó atribuir audio nuevo al puente D. Véase :doc:`/engineering/external-reconciliation`.

Probar entradas de longitud igual al ancho solicitado detectó una divergencia
del intérprete en el reloj. Conservar un caso mínimo antes de atribuir el
síntoma al equipo. Véase :doc:`/architecture/upstream`.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

Los controles documentales pendientes incluyen navegación, referencias, advertencias y reproducibilidad. Se registran cero renders y cero construcciones Sphinx.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q03-03
------------------------------------------

Las dos fallas legacy históricas se preservan. Tres ensayos mínimos del guard de entorno sobre coord-0031 demostraron que NODE_PATH o NODE_OPTIONS heredados producen el rechazo previo de entorno; con entorno sintético limpio se alcanza el rechazo de resolución PATH. No se ejecutaron los contratos completos de activación, no se aplicaron exportaciones ni se alteraron los oráculos.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0002/XPR-TSK-ASIS-Q03-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q03-04
-----------------------------------------------

La comparación de catálogos sobre baseline auténtico y candidato recuperado produce las mismas filas observadas y discrepancias. Se verificaron controles negativos de cardinalidad igual y contenido distinto, desplazamiento y ambigüedad. Cuatro casos de un modelo puro legacy conservan precedencia de rechazo sin exportaciones ni ejecución de contratos completos.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0003/XPR-TSK-ASIS-Q03-04/evidence.json``. Adjudicación pendiente.


Custodia de evidencia histórica de calidad
------------------------------------------

Se propone reubicar ocho rutas de calidad mediante renombres exactos. Los registros históricos conservan revisión, identidad y significado; las referencias a los resultados no implican una ejecución nueva. Los módulos sucesores reproducen con igualdad binaria los informes de clasificación de catálogos y procedencia de líneas sobre las revisiones exactas de ASIS-0003. Los oráculos y cuatro discrepancias se conservan; no se regeneran catálogos ni se acredita equivalencia funcional.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0004/XPR-TSK-ASIS-Q03-05/migration_inventory.json`` y ``.agents/workspace/workspace-integrity/runs/w03-as-is-0004/XPR-TSK-ASIS-Q03-05/consumer_resolution.json``. Adjudicación pendiente.

Los ocho registros históricos de calidad conservan su revisión,
modo, blob e identidad original. Sus localizadores candidatos se
declaran en ``quality_evidence_locators.json`` del workspace
``workspace-integrity/runs/historical-quality-baseline``. La
resolución por identidad no cambia el resultado de un control
histórico, no regenera catálogos y no acredita ejecución legacy.
