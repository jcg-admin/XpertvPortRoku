Separación de selección y estado local
=====================================

El descriptor de metadatos de la sonda no usa el estado de reproducción
para inferir el contenedor, el protocolo, el códec o la capacidad de la
familia. Un contenedor mal colocado no oculta un códec explícito. Un
resultado positivo por familia no demuestra decodificación, perfil,
pistas ni transporte efectivos. VideoPlayer conserva el estado del nodo
y la política de recuperación; su selector puro omite sólo alternativas
con incompatibilidad conocida. Una alternativa desconocida no se
registra como compatible.

En Vivo se reproduce el rechazo de un evento error desfasado mientras
el mismo nodo todavía está en buffering, sin consumir la alternativa.
Un error cuyo estado coincide sigue utilizando la alternativa. Eso no
autentica el origen de un evento que coincida con el estado después de
cambiar la fuente. La guía extrae la medición de ancho; no se atribuye
al modelo comportamiento de foco ni render del hardware.

Los cuatro transportes de la campaña loopback se cuentan una sola vez.
Se retira el init fMP4, y se varía el tipo MIME de MP4 conservando sus
bytes. El recurso ausente genera 404; restaurarlo permite a una ejecución
nueva de ffprobe reproducir los mismos PTS. No se acredita recuperación
automática Roku, tolerancia de su reproductor a MIME o disponibilidad CDN.

No se reintentó la materialización rechazada de las referencias
multiplataforma. Este incremento no les atribuye datos nuevos; usa
fuentes locales y fixtures sintéticos. Sin BLD07, OTA ni prueba física.
