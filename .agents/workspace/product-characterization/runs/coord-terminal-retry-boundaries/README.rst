Límites de reintento y propiedad
================================

El fallo terminal de VOD se reproduce con
`run_vod_timeout_resources.mjs terminal-lock-red` y pasa con
`terminal-lock`. Los modos `finished` y `green` verifican el fin
natural y el timeout. Son avisos controlados, no el orden de Roku físico.

La ventana HLS local puede retirar segmentos antiguos y por eso no
publica EVENT. El contraste es
`RFC 8216, sección 4.3.3.5 <https://www.rfc-editor.org/rfc/rfc8216.html#section-4.3.3.5>`_.
La prueba no acredita continuidad física ni cambia la lista de origen.

Las bitácoras de búsqueda y subtítulos corresponden a caracterización de
código productivo con dobles. La renovación Portal usa una sesión sintética;
no se solicitó contenido ni se contactó al proveedor.

El arnés multimedia rechaza un par explícito incompleto antes de ejecutar
herramientas. El pase positivo usa FFmpeg/FFprobe Linux y cuatro medios
sintéticos con HTTP loopback, no el binario Windows propuesto.

Bridge: el reintento de limpieza tras un error transitorio se retuvo en
revisión y no forma parte de esta entrega. Una ruta distinta conserva al
sucesor en el arnés; la misma ruta recreada no tiene garantía de identidad.
No se adjudica un retiro por identidad ni un resultado Windows/NTFS.
