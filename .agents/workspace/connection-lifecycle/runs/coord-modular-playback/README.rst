Contraste de formatos y alcance local
====================================

El criterio de diseño autorizado distingue los metadatos declarados por el
proveedor (por ejemplo, ``videoFormat`` y ``encodeFormat``) del transporte,
el formato observado, las pistas y la capacidad efectiva de Roku. La
descripción de Dirección sobre Jixen, macOS, webOS, Hisense y Windows es el
insumo de referencia de este corte; Library no materializó los cuatro
archivos multiplataforma localizados. No se pretende haber inspeccionado
esos originales ni haber consultado el CDN.

La prueba Node/BrightScript usa recursos sintéticos por HTTP loopback:
HLS con MPEG-TS, HLS con fMP4, MPEG-TS progresivo y MP4 progresivo.
El clasificador productivo se ejecuta en BrightScript y FFmpeg/ffprobe
sólo verifican las pistas AVC/AAC y el transporte, fuera del producto.
Un segmento ausente se distingue de un códec no compatible aun cuando
el manifiesto y los primeros fotogramas son idénticos. El resultado no
acredita decodificación en el nodo Video de un Roku físico.

Las pruebas de VOD verifican el límite de búsqueda temporal de fuentes
cortas y la propiedad del estado de la interfaz explícita ``vodUrl``.
El contrato de dicha interfaz no acredita por sí solo el recorrido
normal de selección de catálogo ni recuperación Live/VOD en hardware.

En el recorrido habitual se verifica por separado un error inmediato de
la fuente de reemplazo previo a ``buffering``. El estado coincidente del
nodo habilita la recuperación local sólo después de instalar el contenido.
Un evento tardío indistinguible con el mismo estado tras el cambio aún
requiere evidencia discriminante; no se presenta como garantía nativa.
