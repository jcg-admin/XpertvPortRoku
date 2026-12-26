# C06: reproducción directa y procedencia de formato

La prueba de traspaso ejecuta `PlayUrl` sobre sustitutos del nodo Video y
del SDK. Prueba los comandos y el contexto HTTP, no las solicitudes de
un dispositivo. La prueba de VOD por URL ejecuta `OnVodUrlSet` y sus
callbacks: el dueño Live se retira antes del nuevo intento. Los grupos
y episodios no aportan evidencia para bloquear una variante individual.
En el caso de capacidad indeterminada, RED abortó dos ejecuciones:
siete comprobaciones concluyeron y cinco no llegaron a ejecutarse.
No se registran estas últimas como aserciones fallidas.

El arnés `build/roku-only/hls/run_direct_media.mjs` genera cuatro
fixtures AVC con AAC-LC estéreo silencioso. BrightScript ejecuta la
clasificación productiva; FFprobe y FFmpeg verifican por HTTP loopback
los códecs, las pistas y el transporte. El arnés diferencia MP4 y TS
progresivos de HLS con segmentos TS y HLS con fragmentos MP4. FFmpeg
sólo participa en el laboratorio, no en el producto. La decodificación
de TS progresivo en FFmpeg no acredita compatibilidad en Roku.

La política actual consulta `CanDecodeVideo`. No se infiere la
capacidad de reproducir una pista por el idioma, por un descriptor
de presentación ni por el conjunto de códecs de un grupo HLS.
Una consulta `CanDecodeAudio` necesita un formato de audio concreto y
debe considerar la salida actual; no prueba que se haya escuchado audio.

Referencias: [especificaciones multimedia de
Roku](https://developer.roku.com/dev/docs/media),
[Video](https://developer.roku.com/dev/docs/video),
[metadatos de contenido](https://developer.roku.com/dev/docs/content-metadata)
e [ifDeviceInfo](https://developer.roku.com/dev/docs/ifdeviceinfo).
Jixen `service/provider.js` y webOS `magis.js` distinguen
`videoFormat` y `encodeFormat`. El fixture WebOS
`tests/vod-seek-landing.test.js` contempla TS con H.265. Son
referencias de esquema, no evidencia del CDN ni fuente de código copiado.

Roku físico, proveedor real y autonomía integral: no ejecutados en
esta revisión. El candidato 0006 no cambia. No se genera paquete.
