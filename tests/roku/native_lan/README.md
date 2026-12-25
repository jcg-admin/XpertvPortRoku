# Roku físico: fixture de calificación LAN

El kit incluye fuentes de un canal diagnóstico aislado, sin Portal ni OTA.
No realiza sideload; sólo Dirección podrá instalar manualmente el ZIP generado.
Acredita un control de plataforma Video, no el flujo productivo, Bridge ni Portal. Los fixtures son originales: patrón
de color móvil y tono diagnóstico de 440 Hz, sin música ni contenido externo.

1. Use una LAN aislada sin acceso externo y dos IP privadas distintas. No
   publique el puerto en Internet. Restrinja el firewall a la IP del equipo Roku.
2. Antes de abrir el servidor, calcule y anote SHA-256 del ZIP recibido y
   `media-manifest.json`. Use Python 3.12 en la computadora de laboratorio.
3. Inicie explícitamente, sustituyendo las IP de ejemplo por las de la LAN:

       python serve_lan.py --bind 192.168.10.20 --client-ip 192.168.10.30 --port 8765

   El servidor valida todos los bytes antes de atender y no lista directorios.
   Sólo sirve un conjunto fijo de rutas a ese cliente. Termine con Ctrl+C y
   quite la regla temporal de firewall. No incluye TLS; úselo sólo en LAN.
4. Prepare el ZIP diagnóstico en forma reproducible para el origen aprobado:

       python build_channel.py --lan-ip 192.168.10.20 --port 8765 --output diagnostico.zip

   Anote el SHA que imprime. Si Dirección lo autoriza, haga sideload **manual**
   de ese ZIP. El menú elige sólo los cuatro casos de este kit; no acepta
   entradas externas ni abre Portal. No use actualización OTA. Registre el
   SHA de esta entrega y el SHA específico de su ZIP configurado; el canal
   aislado no se identifica con un commit del producto. Use valores nulos en
   el campo commit si no se han versionado estas fuentes y conserve ambos SHA.
5. Registre los cuatro casos en una copia de `native-results-template.json`:

   - ROKU-LAN-HLS-VIDEO: `/media/video/index.m3u8`, cuatro segmentos, movimiento y sin audio.
   - ROKU-LAN-HLS-AV: `/media/av/index.m3u8`, movimiento y tono con sonido habilitado.
   - ROKU-LAN-TS-AV: `/media/av.ts`, movimiento y tono. Sólo evaluar Range si el canal lo solicita;
     no atribuir automáticamente trazabilidad PTS ni recuperación. La prueba
     directa deja StreamFormat sin fijar: se observa capacidad/inferencia del
     modelo, no se garantiza soporte de TS progresivo.
   - ROKU-LAN-SUBRIP: `/media/diagnostic.srt` como pista externa del canal; observar dos
     rótulos en intervalos separados. SRT aquí significa subtítulos SubRip, no
     el protocolo de transporte SRT. Active «XPR diagnostico» y subtítulos en
     las opciones de Video. Si el equipo no lista la pista, regístrelo como
     comportamiento observado, no asuma un PASS.

   Para cada caso: PASS/FAIL/NOT_RUN, observación real, consola o captura con
   marca de caso y timestamp. No incluir IP innecesaria, serie, claves o
   credenciales al compartir. No considerar un HTTP 200 como reproducción
   aprobada. Anote modelo, versión/build de Roku OS, commit/árbol, versión
   de manifest, SHA del paquete y SHA del kit. El equipo no se utilizó
   para preparar este kit; todo resultado nativo empieza NOT_RUN.

6. Guarde bitácoras/capturas junto al acta como archivos sin datos de
   credenciales. Indique en `evidence` sus rutas relativas. Empaque así:

       python pack_roku_results.py native-results.json roku-native-results.zip

   Devuelva este ZIP. No convierta NOT_RUN en PASS sólo por contenido visto
   en otro equipo o por éxito HTTP. El validador no concede aceptación.

## Verificación del laboratorio

FFmpeg/FFprobe 7.1.6: AVC Main, yuv420p, 320×180 a 24 fps; AAC a 48 kHz en
fixture AV. Playlist master y playlists media, TS directo y dos cues SubRip
decodificados localmente. `python -B verify_server.py` prueba sólo loopback,
incluido HTTP 206/416 y acceso no autorizado; no inicia servicio LAN.

Autoridad de la pista externa: [Roku Content metadata](https://developer.roku.com/dev/docs/content-metadata), campo SubtitleTracks.
