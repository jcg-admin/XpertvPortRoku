Multimedia, concurrencia y recursos del canal
=============================================

Lectura estática de 8656d3b. Las rutas parten de ``components/``. H corresponde a ``17c82.brs``, P a ``5ac93.brs``, R a ``Tasks/68d2f.brs``. Los tiempos son parámetros de código. No se midieron latencias ni se probaron servicios.

Televisión en vivo
------------------

1. H:3414–3474, ``PlayLiveItem``, configura vista, canal e historial, asigna generación y arma vigilancia de arranque de 15 s. P:844–995, ``OnChannelCodeSet``, detiene el video anterior e inicia la resolución del distribuidor y licencia. Se filtran respuestas por generación. La caché SLB caduca después de 300 s (P:282–295).
2. P:996–1045, ``TryStartPlayback``, requiere ambos resultados. Sin candidatos informa error. ``StartLive`` detiene el proxy anterior y crea ManifestProxy. Al recibir ready, Video consume HTTP en 127.0.0.1:8888/live.m3u8 (puerto en ``source/b540f.brs:48`` desde la raíz del canal). Al recibir error de inicialización prueba la URL directa. P:1426–1481 consume alternativas de la lista ante errores de Video.
3. R:4–82, ``RunProxy``, mantiene roStreamSocket con Listen(4) y espera de 250 ms en ciclo. El código fija puerto sin especificar interfaz. No se comprobó el alcance de escucha. Atiende un cliente por vez, intenta leer hasta 4096 bytes con 100 iteraciones y pausas de 5 ms, entrega una respuesta y cierra el cliente.
4. R:84–232 obtiene manifiestos mediante GET síncrono, con certificados, encabezados y SetMinimumTransferRate(100,8), sin plazo total explícito. Hace tres lecturas por candidato incluso con éxito inicial. Cambia de candidato si ninguna contiene #EXTM3U. Conserva hasta 24 bloques tras cada lote y publica los seis más recientes con secuencia local. Si falla el origen puede repetir la ventana anterior. Responde HTTP 200 o 503 si queda vacía. Reenvía referencias a segmentos sin descargar sus bytes. No se observa un túnel de propósito general en este flujo.
5. H:3475–3618 controla recuperación en pantalla completa. Tras reproducir vigila buffering por 20 s. Ante falla espera 50 ms, reintenta una vez el canal que funcionaba y luego busca otro elegible. Si se agotan, detiene y muestra LIVE-003. Al volver a playing limpia canales intentados. La vista integrada queda fuera de RecoveryQueue.

Video bajo demanda
------------------

-  H:3348 y P:209–323, 520–652. El contenido dispara solicitudes de SLB y licencia. Se ordenan variantes por puntuación ascendente. Sin HEVC, con primera opción penalizada o incompatible y puente configurado, se intenta la PC.
-  P:730–813 y ``Tasks/7be14.brs:4–47``. ProbeTask prueba secuencialmente GET con rango de un byte, espera 6 s por origen y cancela al vencer. Elige el primer 2xx o devuelve la primera URL si fallan todas. El reproductor valida generación e intento. Ante error inicial de formato pasa a otra variante, y ante otros errores prueba orígenes posteriores. El cambio de variante usa temporizador de 250 ms. Agotadas las variantes puede intentar el puente (P:1426–1490).
-  P:653–717 y ``Tasks/BridgeTask.brs:5–105``. HTTP predeterminado, admite esquema explícito. GET /ping espera 2 s. POST /session envía JSON con candidatos, metadatos y posición, espera 18 s y requiere 200, éxito y URL HLS. Ambos cancelan al vencer. POST /stop espera hasta 1.2 s y devuelve éxito local sin validar la respuesta. Ese resultado no acredita el cierre remoto.
-  P:1255–1295, 1511–1560. PlayUrl entrega ContentNode a Video y habilita navegación temporal en VOD. Se intenta seleccionar audio español. H:3641–3674 y P:1571–1606 cancelan vigilancia, invalidan generaciones, detienen tareas de resolución, sondeo, sesión, temporizador de cambio, Video y proxy. Si se usó la PC lanzan una tarea de cierre. R no cierra explícitamente el listener al interrumpirse. Verificar liberación real en Roku durante cambios rápidos. No hay evidencia dinámica de fuga.
-  P:1315–1353 y ``Tasks/8f036.brs:4–27``. SrtTask descarga a archivo temporal, recurre a GET en memoria si falla su lectura o el estado HTTP y devuelve marcas de tiempo. No se ve eliminación del archivo en esta rutina. Medir crecimiento durante una sesión larga.

Hallazgos y regresiones propuestas
----------------------------------

**M-01 · Concurrencia de subtítulos, potencial.** P:1315–1353, 1571–1606. Con dos pistas sin caché, solicitar A, luego B, entregar B y por último A. Se espera mantener B. El manejador usa la última URL pendiente para guardar cualquier respuesta y vuelve a mostrar subtítulos aunque se hayan apagado. Esto podría sustituir B por A y contaminar la caché. Confianza alta en la falta de correlación, pendiente confirmar entrega tardía en SceneGraph. Asociar generación y URL a cada tarea, invalidarlas al apagar y probar ambos órdenes y cierre anticipado con pistas locales distintas.

**M-02 · Secuencia HLS, limitación confirmada en código.** R:132–192. Procesar en IngestManifest una lista local con segmentos 10.ts y 11.ts separados por #EXT-X-DISCONTINUITY. Se espera conservar el cambio de línea temporal. Tras el primer segmento, la rama de etiquetas #EXT-X- descarta la marca sin agregarla al bloque pendiente. Puede afectar sincronización al cambiar de fuente. Confianza alta en la omisión, efecto audiovisual pendiente. Conservar etiquetas por segmento y verificar que la salida contenga exactamente una marca antes de 11.ts en ventanas superpuestas.

M-01 sigue pendiente. En M-02, audit.py ejecutó dos ingestas idénticas en brs y comprobó que se conservan dos segmentos sin la marca intermedia. Falta probar ventanas desplazadas y el reproductor. Registrar únicamente generación, estado, conteos y tiempos. Evitar capturar URLs de reproducción impresas por P:697, 1270.


Observación documental XPR-TSK-ASIS-D03-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

La fuente Bridge de inc-0018 usa FFmpeg para sondeo stderr y transcodificación H.264/AAC; FFprobe es instrumento de cualificación, no la llamada del sondeo productivo. TsAudioProxy privado modifica selección PMT/PID, no acredita recodificación.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D03-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
