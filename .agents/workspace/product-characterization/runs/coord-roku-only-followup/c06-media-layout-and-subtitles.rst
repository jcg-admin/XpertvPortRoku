C06: disposición de medios y subtítulos
=======================================

XPR-TSK-ASIS-C06-01 · XPR-PBI-ASIS-C06 · XPR-REQ-TOBE-ROKU-AUTONOMY

Live: ManifestProxy no puede sintetizar correctamente ventanas que
requieren mapa de inicialización o rangos de bytes. Las variantes con
esas etiquetas se entregan al Video nativo con la fuente observada y
sus cabeceras, incluso cuando proceden del alterno. Se conserva el
comportamiento de las listas de segmentos TS ordinarias. RED 2 PASS y
12 FAIL; GREEN 14 PASS. Los casos prueban el traspaso, no la decodificación
física de fMP4 o de playlists con rangos. Se debe observar el dispositivo
antes de adjudicar esa parte.

VOD: el subtítulo ya no convierte a entero el reloj de render. Se probó
la aparición, el intervalo sin cue, la búsqueda hacia atrás y el ajuste
de sincronización sobre la posición del nodo. RED 1 PASS y 4 FAIL; GREEN
5 PASS. No cambia CurPos de progreso ni el comportamiento de seek.

Calidad: 78 controles offline del ejecutor y dos del preflight Desktop.
La mejora Desktop no reproduce la campaña Windows, no cambia el criterio
ACL ni acredita resultados nativos. Sin ZIP, despliegue, BLD07 o push.
El candidato 0005 y su adjudicación física permanecen sin cambios.
