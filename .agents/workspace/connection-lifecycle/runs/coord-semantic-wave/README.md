# C06: refactorización semántica, primer corte

Los cambios funcionales conservan RED y GREEN en Git: ejemplo neutro
de Puente, consumo terminal de elementos Live, datos no privados en
DebugScreen, propiedad de la selección de subtítulos y error VOD
neutro cuando no se conoce el códec. No se altera la caché existente
ni se convierte un fallo genérico en evidencia HEVC.

Las refactorizaciones tienen bitácoras antes/después idénticas, no
RED artificial: catálogo disponible sin una falsa señal de capacidad,
color auxiliar del menú y flags con nombres descriptivos, e inventario
de Portal separado del runtime. Se preservan las comprobaciones por
episodio y los contratos de configuración y valor. Las seis aserciones
sintéticas de Portal demuestran orden, normalización, precedencia y
exclusiones sin contactar al proveedor. Su suite existente conserva
doce controles. Los 12 registros documentales se mantienen; sólo los
mismos 10 defaults conservan orden en el código de ejecución.

Se trata de un subconjunto de la refactorización integral. No se
modificaron el protocolo, credenciales, endpoints ni la activación.
La campaña general permanece en 362, sin sumar pruebas dirigidas.
Inventario de código: 47 rutas Python. C06 activo, física NOT_RUN.
