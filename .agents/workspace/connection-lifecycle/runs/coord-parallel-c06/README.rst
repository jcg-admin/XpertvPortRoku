C06: transición Live/VOD y separación de responsabilidades
==========================================================

Regresiones dirigidas
---------------------

Se ejercitó la entrada habitual de VOD con callbacks del proxy Live
anterior: retirar el proxy antes de cargar el título impide reiniciar
el canal por un evento tardío. El selector de contexto VOD conserva la
selección por índice, el respaldo y la propiedad de cada flujo. Se usaron
marcadores sintéticos, sin solicitar datos de proveedor.

En TS, un STOP observado al leer la petición de un cliente pendiente
interrumpe el bucle antes de otra lectura de origen o envío activo.
Los controles son pruebas locales con dobles, no tiempos de Roku físico.

El cálculo de ventana visible se comparte entre Vivo y VOD; HomeScreen
conserva la selección y VOD conserva la paginación. Del Portal se retiró
sólo el wrapper ``Q`` sin consumidores activos. Se conservan los
escapes usados y la activación automática. La propuesta de extraer los
mensajes de error queda sin integrar hasta conciliar sus consumidores
auxiliares, sin invalidar sus evidencias históricas.

Contraste con las referencias recuperadas
-----------------------------------------

En ``provider.js`` (Jixen), ``catalog.cjs`` (Hisense) y las dos copias de
``magis.js`` (webOS y la aplicación incluida en macOS) se identificaron
``audioTrackPenalty``, ``mediaScore`` y ``trackHeight`` como criterios
separados. La preferencia declarada de idioma es una política de selección,
no una prueba del audio efectivo. La extracción local preserva tal
distinción: ``VodAudioPreference`` conserva el criterio de idioma y
``VodRouteContext`` no decide capacidad, transporte ni aceptación.
No se copió código de referencia ni se presupuso la misma negociación
del CDN. La revalidación de custodia fue local.

Conclusión: comprobación de código productivo local; sin Roku físico,
OTA, paquetes ni repetición de la autenticación GitHub.
