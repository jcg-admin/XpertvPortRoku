Cualificación dirigida BUILD-0026-01
====================================

La referencia es coord-0026 y el padre local es inc-0013. La autoridad
BLD07 independiente verifica 12 actividades y 605 registros; se preservan
los 278 registros Roku integrados y se propone añadir las evidencias.
Los runtimes privados existentes son brs 0.45.0 y bsc 0.73.9.

R03 y R05: transición y confirmación
-----------------------------------

RED: tres de 14 contratos pasan y once no satisfacen el oráculo. Los
casos dependientes de confirmación no constituyen defectos independientes.
StreamAndPatch procesa tres bloques en la misma tarea mediante dobles de
socket: la PMT emitida cambia de PID 257 a 263 y el reporte original
permanece 257/263. El flujo real del menú reconstruye la lista antes de
OK y conserva el cursor, permitiendo confirmar otra pista o contexto.
GREEN y REFACTOR: 14/14, con informes iguales. Se actualiza el reporte
tras procesar una PMT completa válida; se conserva la selección existente
por ordinal y ranking. El inventario y el índice reportados corresponden
a la PMT procesada. El consumidor comprueba nodo, generación, reporte
vigente e índice. Un inventario observado de una pista no vuelve a
ofrecer pistas mediante metadatos de variante. La confirmación del menú
se difiere si cambia la lista o contexto de reproducción; no se impone
fallback. Una confirmación posterior puede aplicar la opción actual.

Los reportes efectivos se inyectan en el consumidor real: 257/263,
263/257 y 263. Se conservan cinco controles A, seis observaciones PMT
(incluida una repetición sin otra publicación registrada), PMT fragmentada
intacta, 14 casos históricos TS y diez controles de integración del
reproductor. A09 sigue siendo observación; A02--A05 directos no quedan
corregidos por la protección del recorrido UI. La estabilidad de una
selección ya activa entre productores, la atomicidad de notificaciones
nativas y el comportamiento integral SceneGraph quedan pendientes.
No se infiere identidad universal de ordinal, PID, idioma o versión PMT.

R04 y R02: fronteras de consumidores
-----------------------------------

Once observaciones de ReadVodRange con dobles: nombres ETag mixtos,
valores ausentes, débiles y fuertes, cabeceras repetidas, rango y
cancelación. Un mapa sensible a mayúsculas con valores contradictorios
conserva el último; un mapa que colapsa claves pierde el primero antes
de leer. Se requiere cualificar la representación nativa y adjudicar
la política. No se modifica R04 ni se atribuye identidad fuerte a
validadores débiles o ausentes. La estimación de 93 s no acredita
continuidad PTS ni duración de presentación.

Cinco observaciones de consumidores CurPos/startSec: 0, 0, 4, 0, 12.
CP10 no se transmite como negativo por las rutas probadas. Una búsqueda
positiva previa puede conservarse; no se prueba transmisión HTTP ni se
introduce coerción. Se conservan R02, C02/C03, condición C06 y L01--L07
pendientes. X01 permanece deshabilitada.

Evidencia y limitaciones
-----------------------

Los primeros intentos de transporte no terminaron; se preservan como
incidencias del arnés, no RED. Se corrigió el aislamiento del doble y
se registraron salidas completas. FormatJson no escapó adecuadamente
los ETag con comillas; se preservó esa observación y se usó un vector
de bytes en la capa de observación. No se alteró el intérprete. El
verificador cuenta únicamente filas numeradas de integración, no la
línea de huella. Los logs y manifiestos se conservan con las fuentes
extraídas por los generadores. BrighterScript valida el candidato sin
diagnósticos. No se acredita Roku nativo, .NET, N4 integral, N5 ni
promoción canónica. X02 P0 restante, X03 abierta. BLD01/BLD04 históricas
preservadas; no se generan ZIP ni nuevas autorizaciones de recurso.
