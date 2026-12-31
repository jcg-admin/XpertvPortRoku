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


Spike técnico: códecs dentro del canal Roku
------------------------------------------

La tarea ``native-media-viability-spike`` evalúa un canal XPR normal, sin
modificar el sistema operativo ni depender de Windows, Bridge o FFmpeg
durante la operación. El Modelo B sigue siendo la aplicación anfitriona
más una biblioteca SceneGraph embebida dentro de un solo instalable. No
es un mecanismo para cargar ejecutables nativos.

Resultado del reconocimiento
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* ``roDeviceInfo.CanDecodeVideo()`` y ``CanDecodeAudio()`` consultan un
  formato específico. No entregan un decodificador programable, cuadros
  sin comprimir, PCM de la pista de Video ni la salida de un codificador.
  La capacidad de audio puede variar con la salida y no equivale a audio
  audible o a una pista disponible. Véase `ifDeviceInfo
  <https://developer.roku.com/dev/docs/ifdeviceinfo>`_.
* `SceneGraph Video <https://developer.roku.com/dev/docs/video>`_ admite
  fuentes ya codificadas mediante ContentNode y permite observar estado,
  posición y pistas. Distingue la pista solicitada de la efectiva. La
  especificación de reproducción `Playing Videos
  <https://developer.roku.com/dev/docs/playing-videos>`_ requiere preparar
  los archivos en un formato que ya acepte el reproductor.
* `ComponentLibrary <https://developer.roku.com/dev/docs/componentlibrary>`_
  define distribución y alcance de componentes SceneGraph, no carga de
  bibliotecas C nativas. En el SDK público examinado no se identificó
  una API de encoder de video/audio, una interfaz de muestras crudas de
  Video para recodificación, ni un mecanismo documentado para lanzar un
  binario externo desde un canal. Esto no afirma que el silicio carezca
  de bloques de codificación.
* Las bibliotecas C/C++ de códecs o FFmpeg necesitarían una ABI y un
  cargador soportados, acceso a las muestras y revisión de licencias,
  avisos y posibles patentes. Incluir los archivos en un ZIP no
  satisface ninguna de esas condiciones. Una implementación en el
  lenguaje del SDK podría demostrar una etapa aislada, pero no se
  aprueba como motor si no puede reconstruir, codificar y entregar una
  salida sincronizada en tiempo real.
* El SDK local ``dev-doc-v2.0.tar.gz`` y las muestras de Video/Dolby
  corresponden a APIs de reproducción y diagnóstico. En Playlet
  0.48.11, ``DashManifest.bs`` construye un manifiesto a partir de
  representaciones que ya están codificadas; no transcodifica. Cambiar
  manifiesto o contenedor no convierte HEVC en AVC.

Decisión: **viabilidad no demostrada; no incorporar transcodificación
al producto con las API públicas documentadas en este corte.** Mantener
reproducción directa y selección de variantes compatibles. No usar un
jailbreak como dependencia ni como sustituto del requisito. Reabrir
sólo ante una API soportada para muestras, codificación y salida, o
evidencia reproducible de una implementación dentro del entorno
oficial. No se generó ni instaló un paquete para este spike.

Protocolo físico y umbrales propuestos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

1. Usar medios sintéticos o propios y localmente autorizados, con
   inventario exacto codec/perfil/nivel/resolución/frecuencia/contenedor,
   huella, dos idiomas distinguibles y subtítulos de referencia.
   Conservar versión exacta de código, firmware, modelo y modo de salida;
   no guardar IP, identificadores ni credenciales. No reutilizar
   aceptaciones entre revisiones.
2. Control positivo de DirectPlay: Roku Express 3900RW con AVC 720p30
   y 1080p30; Roku 4K con AVC de control y HEVC 2160p30/60 sólo donde el
   modelo y la consulta de formato lo permitan. Probar HLS y DASH por
   separado cuando exista una fuente compatible. HEVC 4K en el
   Express es una prueba negativa de selección, no una meta física de
   decodificación para ese modelo. Revisar la diferencia de interfaz y
   salida de video con las `especificaciones de hardware
   <https://developer.roku.com/dev/docs/hardware>`_.
3. En el mismo dispositivo, firmware y fuente: 30 s de línea base;
   cinco arranques fríos y cinco calientes; tres corridas de cinco
   minutos y una de quince minutos. Capturar tiempo al primer cuadro,
   continuidad de posición e imagen, interrupciones, duración de
   rebuffer y pico/tendencia de CPU, memoria residente y gráfica.
   Distinguir FPS de interfaz del Video observado: `Roku Resource Monitor
   <https://developer.roku.com/dev/docs/resource-monitor>`_ reporta
   métricas de aplicación, no rendimiento del encoder. Medir, cuando
   aplique, con y sin perfilado para no confundir su coste.
4. Verificar A/V con destello y pulso coincidentes en medio sintético,
   tanto al inicio como al cambiar pista, buscar o reanudar. Propuesta
   para evaluar: desfase absoluto de hasta 100 ms (medir y documentar
   la resolución del instrumento), sin deriva creciente; audio en
   el idioma realmente escuchado y texto de la pista visible, no sólo
   filas activas en la interfaz. Distinguir pérdida de cuadros, errores
   y falta de acceso.
5. No ejecutar una PoC de transcodificación sin la interfaz soportada
   del paso anterior. Si se habilita, retener evidencia independiente
   de que la entrada es HEVC y la salida decodificable es AVC; comprobar
   perfil, duración, marcas de tiempo, cuadros y pistas/subtítulos.
   Propuesta para aprobar rendimiento: producir al menos un segundo
   de salida por segundo real sostenido sin retroceso de búfer, sin
   pérdida de cuadros atribuible al motor ni crecimiento continuo de
   memoria, y preservar el límite de sincronización acordado. Medir
   latencia de arranque y compararla con la línea base antes de
   acordar un límite de producto.

Estado de ejecución: revisión documental realizada; controles HD,
4K y transcodificación física **NOT_RUN**. Reproducción de un medio
ya preparado no demuestra codificación. El resultado del spike no
adjudica C06, BLD07 ni Quality Gate.

Fronteras del laboratorio siguiente
------------------------------------

La capacidad máxima documentada de una familia no equivale a la
resolución de salida, interfaz, fuente ni perfil de decodificación
efectivamente disponible. SettingsCodecPresentation distingue esos
campos y representa por separado el resultado de las consultas HEVC
4K Main y Main 10; las respuestas desconocidas no se transforman
en incompatibilidad verificada. No certifica el modelo regional ni
la reproducción real. Mantener la selección nativa compatible antes
de reducir resolución o considerar cualquier procesamiento alternativo.

SubtitleTask es dueño de la adquisición y el parseo; reconoce SRT y
WebVTT no segmentado con reloj válido, conserva fracciones y texto,
y no muestra bloques NOTE, STYLE o REGION como cues. El mapa temporal
segmentado sin contexto se rechaza; no se afirma soporte íntegro
de WebVTT. CaptionTrackSelection y ApplicationSubtitles separan
identidad, petición pendiente, carga admitida y overlay activo.
Una negativa HTTP o finalización retirada no puede aportar cues al
caché vigente. Una respuesta no legible no desencadena un segundo GET
no verificado; se informa una falla local depurada y se limpia el
recurso temporal. La elección distingue dos pistas externas del mismo
idioma sin mostrar direcciones de fuente. El texto lógico de un doble
no demuestra renderizado, sincronización o audibilidad física.

La comprobación del proveedor y del dispositivo queda separada del
parser, del menú, de los dobles y del empaquetado. El motor experimental
continúa en su propia genealogía y no se incorpora al Modelo B por
tener resultados de FFmpeg sobre Linux.

El resumen de calidad no utiliza un identificador de audio como
calidad de video. El formato AAC observado conserva sus aliases
AAC_ADIF, AAC_ADTS y AAC_LATM como descripción AAC; un dato
desconocido no se confirma ni se convierte en una inferencia de
reproducción. La etiqueta y la selección nativa de idioma permanecen
separadas de la variante y no prueban sonido audible.

La recuperación VOD por timeout maduro requiere una posición
confirmada de la selección vigente y una ruta directa explícita.
Retira el renderer anterior, conserva el ticket de seek acotado
por generación y variante e impide una cascada de watchdog en el
intento recuperado. No prolonga el plazo individual, no reemplaza
un seek manual pendiente ni exige Bridge. Es un oráculo sintético
de ownership y transición, no prueba de la causa de VOD-002 en
LAB-0010 ni de la recuperación perceptible en Roku.

Decisión de autonomía y límites de evidencia
-------------------------------------------

El objetivo P0 es operación multimedia autónoma en Roku. Bridge
permanece un complemento independiente, no una condición de selección
de fuente ni un criterio de cumplimiento. La estrategia primero
evalúa una variante reproducible por los decodificadores nativos,
después una variante disponible de resolución inferior y sólo ante
ausencia de alternativa investiga procesamiento local soportado.
Remultiplexar preserva el códec, decodificar alimenta el renderer y
transcodificar exige una cadena de decodificación, escala cuando
corresponda, codificación y multiplexación. No se intercambian estas
capacidades por el solo nombre del contenedor. Si no existe interfaz
oficial de codificación o ejecución nativa, registrar el impedimento
sin sustituir el objetivo por un servicio externo obligatorio.

El corte experimental 4K→1080 acredita conversión HEVC Main 10
por software y 0.71 veces tiempo real en Linux x86-64, no
reproducción sostenida en Roku. El ensayo de 30/60 FPS,
1080/720/480, memoria, latencia y continuidad segmentada se
registra por configuración y entorno; compilación cruzada o QEMU
no certifican ABI Roku ni aceleración por hardware. El motor no
forma parte de LAB-0010 o LAB-0011; resultados del producto y
del experimento no se transfieren.

La identificación productiva usa aliases y valores exactos documentados,
incluidas entradas de sample-entry acotadas, no coincidencias por
subcadena. Una familia desconocida no se convierte en códec confirmado.
El resultado general de decodificación AVC no implica confirmación
UHD; consultar la variante y preservar incertidumbre cuando las
observaciones son contradictorias, sin ocultar límites conocidos
del equipo o un rechazo explícito. El fallback a una alternativa
compatible se prueba con datos controlados, no con una cualificación
física de la fuente.

Las declaraciones de códec o contenedor que no son textuales no
se convierten por ToStr en una etiqueta ni deben abortar la
selección. Conservar evidencia de campos válidos hermanos y
anidados, sin imponer compatibilidad cuando un campo es inválido.
El caso está verificado con fixtures de metadatos sintéticos; no
modifica permisos del proveedor.

Los aliases de una misma rendición y su metadato anidado deben
correlacionarse antes de declarar identidad de códec. Datos
contradictorios permanecen inciertos y no transfieren un rechazo
general a una fuente potencialmente elegible. Las dimensiones
y pistas de calidad se interpretan por números completos y
familias documentadas, no prefijos malformados o texto que niega
una resolución. La entrega de una variante y la observación
del renderer se mantienen separadas. Los casos se verifican
en fixtures productivos, no con una decodificación física.

Avisos asíncronos del inventario nativo
-------------------------------------

En los incrementos posteriores a LAB-0013, una solicitud manual
de idioma conserva un registro pendiente: el aviso de pista
efectiva puede preceder al inventario que acredita su idioma.
NativeAudioPreference y CaptionTrackSelection completan la
confirmación cuando llega el inventario del intento vigente,
si la solicitud mantiene el ID, la identidad de generación,
título y episodio coincide y el idioma explícito es único.
Un aviso sin epoch, retirado, de otro título o de inventario
ambiguo no concede confirmación. Para subtítulos se exige modo
nativo activo (incluidos los condicionales) y ausencia de
overlay externo; la restauración conserva el modo elegido.

La referencia SDK dev-doc-v2.0, video.md, describe los
inventarios disponibles como susceptibles de ampliarse cuando
el renderer identifica pistas. El campo efectivo no acredita
idioma oído ni subtítulo visible. No se amplía por ello la
compatibilidad del decodificador físico.

Recuperación independiente del carril experimental
--------------------------------------------------

Se recuperó en un clon independiente el corte experimental
``c9eb9f4fc0f88071af26126bdc92bde9e4148fa1`` de un expediente
autorizado. Se conservaron tres commits originales sobre
``789d7596db8f7eff564110c7e63c84dd5824330d``. Ascendencia,
Git Gate 3/3, fsck y diff-check PASS. El resultado corresponde
a recuperación local de genealogía, no a una publicación.
La autenticación Git para el transporte no está disponible
en el entorno; queda pendiente la publicación mediante el
carril experimental autorizado e independiente de develop.

No se acredita aquí un nuevo resultado de transcodificación
física, ni se modifica la arquitectura productiva, el Modelo
B o los laboratorios anteriores. El trabajo experimental y
sus escenarios Linux/Roku conservan evaluaciones separadas.
