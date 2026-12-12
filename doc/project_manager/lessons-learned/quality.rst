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
