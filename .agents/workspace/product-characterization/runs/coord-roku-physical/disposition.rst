Carga HLS sin audio en Roku
===========================

Dirección observó reproducción alrededor del segundo 183 en el canal
diagnóstico. No se importaron imágenes, video, direcciones ni bitácoras
privadas. El registro estructurado conserva el alcance de la observación y
la identidad del kit, no una nueva validación de los originales.

Los dos originales se decodifican localmente. Las listas hijas indican
cuatro segmentos de dos segundos. Sus PTS de video y perfil H.264 coinciden,
pero los tamaños TS difieren y el segmento 02 no tiene el mismo flujo de
video. La lista maestra declara además distintos anchos de banda. El audio
AAC-LC estéreo está presente solamente en el original AV. Ninguna de estas
diferencias establece por sí sola la causa de la espera.

El control pareado parte de AV. Conserva los paquetes de video, PAT, PCR,
PTS/DTS, tamaños y manifiesto de medios; retira AAC de la PMT, recompone su
CRC y sustituye paquetes AAC por paquetes nulos. Se decodificaron las
cuatro listas (dos originales y dos de control); las cuatro parejas
coinciden en bytes H.264, marcas de tiempo y tamaños TS. Se siguió como
referencia RFC 8216, sección 3.2, para la inicialización MPEG-TS.

En loopback se verificaron encabezados, objetos completos, reconstrucción
a partir de rangos contiguos, sufijos y rechazos 416 esperados. El
resultado descarta discrepancias de bytes en los patrones ensayados,
no latencia, reintentos nativos ni estado de la red durante el evento.
Los 50 resultados HTTP de Dirección no incluyen aquí correlación por
caso ni tiempos; 200 y 206 no prueban ausencia de una espera. El canal
diagnóstico no incluye las fuentes productivas de reproducción.

No se modifica el reproductor productivo con esta evidencia. Para aislar
el síntoma, usar las listas hijas directas de la pareja, alternar su orden,
esperar que el nodo quede disponible entre intentos y correlacionar
inicio, primer cuadro y lecturas HTTP. Separar el test de audibilidad y
la observación de subtítulos de la prueba de transporte.
