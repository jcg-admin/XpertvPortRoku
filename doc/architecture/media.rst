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

Control reproducible en Linux
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

``python3 -B research/media/verify_software_transcode.py --evidence /tmp/xpr-linux-software-transcode.json``
requiere FFmpeg/FFprobe locales confiables con libx265 y libx264.
Genera video sintético, lo codifica como HEVC y mide únicamente el tiempo
de la conversión de ese archivo a AVC por software. Comprueba geometría,
frecuencia, duración, cuadros decodificados e integridad de la salida.
La velocidad depende del CPU, los hilos y el preajuste y no se compara
directamente con ensayos de configuraciones distintas.

El control sólo abarca video. Hardware, Roku físico, integración con
``xupertv-lib``, audio, subtítulos y sincronización A/V no se ejecutan.
No depende del kit adjunto ni de herramientas del sistema Roku, y no
agrega ninguna dependencia al Modelo B. Las pruebas del oráculo se
ejecutan en ``research/media`` con ``python3 -B -m unittest``.


Ampliación experimental: condiciones para ejecutar en Roku ARM
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La investigación permanece abierta, con ejecución física **bloqueada**
para el **Express 3900RW / Roku OS 16.0.4** reportado por Dirección. La
rama experimental no cambia el ZIP de LAB-0009 ni las fuentes de la
aplicación o biblioteca productivas. No se repite la prueba previa en
Linux x86_64 y no se traslada su rendimiento a Roku ARM.

* **Vías de ejecución.** El SDK de canales y el modo de desarrollo
  documentado no dan acceso a un entorno para ejecutar FFmpeg como
  proceso nativo. Roku sí ofreció en 2021 el Independent Developer
  Kit (IDK) para apps personales fuera del modelo de canal. En 2023
  retiró el IDK y anunció el fin de la ejecución de esas apps después
  de la actualización de otoño de ese año. No es una alternativa
  acreditada para Roku OS 16.0.4. Véanse `historial oficial del IDK
  <https://blog.roku.com/developer/category/idk>`_ y `entorno de
  desarrollo <https://developer.roku.com/dev/docs/dev-environment>`_.
  No se verificó un mecanismo permitido vigente para este modelo y
  firmware. RootMyRoku permanece como antecedente histórico, no como
  vía de ejecución; no se inspeccionó su archivo ni se evaluó el
  funcionamiento del jailbreak contra el equipo.
* **Arquitectura y ABI.** La `tabla de hardware
  <https://developer.roku.com/dev/docs/hardware>`_ identifica el
  3900X Gilbert con Cortex-A53, 512 MB e interfaz de 720p, con salida
  de reproducción de hasta 1080p. No enumera 3900RW por separado.
  La capacidad de la CPU, incluida la posibilidad de ejecutar
  instrucciones de 32 o 64 bits de la familia ARM, no identifica
  el ABI efectivo del espacio de usuario, el cargador, las
  bibliotecas compartidas ni las llamadas admitidas en ese firmware.
  No se acreditó compatibilidad de binarios FFmpeg con el equipo.
* **Decodificador frente a codificador.** `ifDeviceInfo
  <https://developer.roku.com/dev/docs/ifdeviceinfo>`_ consulta
  decodificación para reproducir; no acredita codificación ni permisos
  para un controlador del sistema. No se encontró un contrato público
  de encoder para el 3900RW. El hardware, la interfaz expuesta y el
  permiso de una aplicación son condiciones distintas. Que un encoder
  aparezca en una compilación de FFmpeg no prueba que se pueda usar.
* **Recuperación.** El `restablecimiento del reproductor
  <https://support.roku.com/es-mx/article/factory-reset-your-roku-tv-player-or-projector>`_
  borra preferencias y desvincula la cuenta; Roku no lo documenta
  como reparación de particiones modificadas. El `modo que reinstala
  el sistema <https://support.roku.com/en-us/article/roku-tv-keeps-restarting>`_
  se documenta para televisores Roku compatibles, no para este
  Express. Antes de cualquier cambio faltaría revisar con Dirección
  un respaldo de datos recuperables y una vía de restauración
  confirmada para el equipo y firmware exactos. No se cambió el
  dispositivo, ni se autoriza restablecerlo.

**Condiciones de reanudación, en ese orden:**

1. Una vía oficialmente soportada o documentada por Roku para
   ejecutar una prueba nativa inofensiva en ese equipo y firmware.
   Identificar cómo instalar y retirar la prueba sin alterar el
   sistema. Si requiriera cambios, primero se necesita un procedimiento
   de recuperación revisado e independiente del ensayo.
2. Identificar, con esa vía, el ABI del espacio de usuario y las
   versiones de runtime y bibliotecas que Roku autoriza. Validar un
   programa pequeño de control con un resultado generado en el
   dispositivo, antes de presuponer que FFmpeg puede cargarse.
3. Verificar, por separado, que la prueba puede decodificar HEVC,
   usar un encoder AVC autorizado y producir salida reproducible.
   Comparar software y hardware sólo si el controlador existe, está
   documentado y la prueba puede confirmar cuál actuó.
4. Con medio sintético o autorizado, verificar 1,800 de 1,800
   cuadros a 720p30 y duración de 60 s; comprobar que la salida
   AVC se decodifica con un verificador independiente. Para tiempo
   real, medir al menos 30 cuadros/s sostenidos sin perder cuadros,
   con la metodología de CPU, memoria, latencia y pruebas repetidas
   del spike. Audio, subtítulos y sincronía A/V son controles
   adicionales, no resultados inferidos de un video sin pistas.

El adjunto del arnés externo no pudo materializarse (HTTP 401 en el
intento previo). El control independiente de Linux quedó en
``1c9f1daa``. Recuperar ese adjunto no resolvería el bloqueo principal:
no hay una vía soportada de ejecución ARM verificada en el dispositivo.


Contrato experimental de motor portable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El spike separa la compilación, emulación, arquitectura portable,
medición con archivos y acceso soportado al equipo. La indisponibilidad
del último no bloquea los controles anteriores.

En ``research/media/engine_contract.py`` un cliente sólo identifica
un fixture autorizado mediante una clave lógica, solicita el perfil
experimental AVC/AAC/MP4 y enumera identidades de audio y subtítulos.
No envía URL, acceso al sistema de archivos, encabezados, argumentos de
ejecución ni instrucciones. Un resultado sólo se considera candidato
si pertenece al mismo trabajo, está listo, conserva las pistas
solicitadas y trae una huella más un conteo de cuadros observado. El
validador no autentica ese resultado ni verifica sus bytes: el emisor se
deberá cotejar con un observador independiente antes de construir una
integración. ``stream_observation.py`` compara identidades, formatos,
idiomas y límites temporales sin depender del orden de las pistas.
Estos controles no comprueban audio audible, subtítulos visibles,
sincronía cuadro a cuadro ni una transcodificación real. El perfil
solicitado expresa un contrato; no implica un motor implementado.

El proceso de datos quedaría separado del cliente: un ejecutor dado
de alta de forma autorizada resuelve fixtures y produce medios; un
observador mide los bytes; un adaptador de UI recibe sólo el resultado
admitido, sin poder lanzar el proceso. El adaptador experimental
``research/media/scenegraph/EngineLifecycle.brs`` modela esa última
frontera con dobles: acepta un identificador lógico de trabajo ya
validado, asigna una generación por intento y devuelve intenciones de
inicio, cancelación y liberación. Sólo el intento vigente puede actualizar
el progreso o terminar el trabajo. El adaptador mantiene los estados
intermedios ``cancelling``, ``releasing`` y ``recovering`` con el
propietario vigente; rechaza nuevas solicitudes mientras espera la
confirmación correspondiente. La recuperación emite sólo la liberación
y difiere la intención de inicio hasta recibir la confirmación de
liberación para el mismo identificador y generación. El estado listo sólo debe
invocarse tras la validación independiente del resultado. La primera versión de este contrato no conectaba un ejecutor. La
integración de laboratorio descrita más adelante no modifica el Modelo B.

El control freestanding de ``arm_linux_smoke.sh`` compila C para
``arm-linux-gnueabihf`` y ``aarch64-linux-gnu``, verifica el campo
Machine de cada ELF y lo ejecuta con QEMU de espacio de usuario.
Se corrió con herramientas Debian extraídas en un directorio temporal,
verificadas contra el índice firmado, sin instalación. Sus dos pasos
PASS demuestran compilación y emulación de **ese control de C**, no
compilación de FFmpeg, compatibilidad de libc con Roku OS, aceleración
ni ejecución física. La observación de controladores de un Linux
genérico tampoco acredita los de Roku. El método de viabilidad del
dispositivo mantiene su bloqueo propio, independiente de esta rama.

Compilación de referencia Linux ARM
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

La receta ``research/media/build_arm_linux_ffmpeg.sh`` recibe una
toolchain y sysroots privados GNU/Linux, fuentes verificadas de FFmpeg
y x264 y un directorio nuevo. Se evaluaron fuentes Debian trixie FFmpeg
7.1.5 y x264 0.164.3108 con GCC 14.2 y QEMU usuario 10.0.13. Los
archivos se obtuvieron mediante APT con índice Debian firmado, sin
instalación de paquetes ni cambios en el anfitrión. El perfil de
compilación es deliberadamente mínimo y de laboratorio: MP4, HEVC
decodificación y AVC por software con libx264; sin red, controlador de
hardware, audio ni subtítulos. No constituye una receta para Roku OS
ni un paquete de distribución. Incluye componentes GPL en el build
de laboratorio; no se redistribuyen binarios.

El control ``research/media/run_arm_linux_ffmpeg_fixture.py`` crea
una imagen animada sintética de 2 s a 160×90 y 30 FPS, llama al
ejecutable para el Linux invitado usando QEMU usuario y valida la salida
en un proceso FFprobe del anfitrión. El oráculo exige un solo video,
AVC, sesenta cuadros decodificables y la misma geometría/cadencia.
Una salida aprobada no acredita compatibilidad con el ABI de un
producto, soporte del encoder por hardware, rendimiento ARM nativo,
ni tiempo real en el dispositivo. Audio, subtítulos y sincronía
audiovisual quedan separados de este control puramente visual.

**Resultado del laboratorio genérico:** FFmpeg y FFprobe se enlazaron
para las dos arquitecturas. Se inspeccionó cada ELF y se comprobó el
arranque del ejecutable bajo su QEMU usuario. El fixture HEVC→AVC de
2 s pasó con 60/60 cuadros a 160×90 en ambos invitados. Los tiempos de
pared de una ejecución fueron 0.4017 s (ARM32) y 0.4140 s (AArch64);
incluyen lanzamiento y emulación y no predicen tiempo real en un
dispositivo. Son resultados distintos al control Linux x86_64 de
720p, que no se repitió. Sin binarios redistribuidos, encoder de
hardware, prueba física, audio, subtítulos o integración del canal.


Evidencia del siguiente incremento experimental
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Para un Linux ARM genérico, la receta registra arquitectura y clase ELF,
cargador Debian, tamaño, huella y dependencias declaradas para cada
binario. Un banner de versión sólo cuenta si QEMU termina con código cero.
En ARM32 exige además EABI v5 con punto flotante por hardware. Que libx264
se enlace estáticamente no implica un ejecutable estático: el perfil
dinámico exige el cargador y puede declarar libc y libm. Estas son
características del Linux invitado, no del ABI de Roku OS.

El manual de `V4L2 Mem2Mem <https://docs.kernel.org/userspace-api/media/v4l/dev-mem2mem.html>`_
describe una interfaz Linux que puede acelerar codificación o
decodificación donde exista un controlador compatible. Ver un backend
en la lista de FFmpeg no demuestra acceso, formatos soportados ni
rendimiento. La referencia local ``dev-doc-v2.0`` documenta
``CanDecodeVideo()`` y ``CanDecodeAudio()`` para reproducción y
``ComponentLibrary`` para componentes SceneGraph, no como interfaz
para codificar o ejecutar un binario. Se cotejó con el
`contrato público ifDeviceInfo <https://developer.roku.com/dev/docs/ifdeviceinfo>`_.
El ensayo de hardware requiere equipo Linux compatible; la ejecución
Roku requiere una interfaz soportada por el fabricante para el modelo
y firmware exactos. Son requisitos independientes.

Los arneses difieren en alcance:

* ``run_synthetic_media_matrix.py`` genera medios para FFmpeg del
  anfitrión Linux y conserva mediciones de software. La continuidad de
  segmentos se verifica sobre los tiempos y cuadros del video que el
  lector restituyó tras codificar HEVC a AVC directamente en MPEG-TS, no
  sobre la reproducción de un cliente de streaming ni la continuidad de sus pistas.
* ``run_arm_linux_ffmpeg_fixture.py --preset sustained`` mide una carga
  visual de 60 segundos en QEMU usuario. Los tiempos, CPU y RSS
  corresponden al proceso emulado en el anfitrión. El oráculo del
  anfitrión vuelve a decodificar el video. El perfil no incluye audio
  ni subtítulos. No permite extrapolar al ARM físico ni a Roku.
* ``scenegraph/run_lifecycle.sh`` verifica con BrightScript las
  transiciones de propiedad, cancelación, recuperación y avisos tardíos.
  No inicia un proceso ni conecta su resultado al nodo ``Video``.

Reproducción del experimento
^^^^^^^^^^^^^^^^^^^^^^^^^^^

Usa fuentes y herramientas Debian trixie cotejadas con su índice APT
firmado, extraídas en un prefijo privado. Conserva la lista exacta de
entradas de esta ejecución en
``research/media/evidence/debian-arm-inputs.sha256``. El directorio de
salida debe ser nuevo. Con el prefijo, fuentes y GNU time verificados,
la secuencia es:

.. code-block:: sh

   sh research/media/build_arm_linux_ffmpeg.sh \
       "$tool_root" "$ffmpeg_source" "$x264_source" "$out" "$triplet"
   python3 -B research/media/run_arm_linux_ffmpeg_fixture.py \
       "$tool_root" "$out" "$triplet" --preset sustained \
       --time-tool "$tool_root/usr/bin/time"
   python3 -B research/media/run_synthetic_media_matrix.py --seconds 2
   python3 -B research/media/run_synthetic_media_matrix.py \
       --seconds 60 --case-index 4

Los tripletes admitidos son ``arm-linux-gnueabihf`` y
``aarch64-linux-gnu``. La descarga y la extracción no forman parte
de la receta offline. La evidencia de APT liga los archivos a los
índices firmados; no se acreditó independientemente la firma en línea
de cada archivo dsc.

Como variante experimental de AArch64, se conservó el compilador y se
recompiló la biblioteca x264 con ``--disable-opencl``. Se reenlazaron
en copia privada los objetos FFmpeg/FFprobe con ``-static`` y esa
biblioteca. Se verificó que ambos ELF carecieran de ``PT_INTERP``
y ``DT_NEEDED``, y arrancaron en QEMU sin ``-L``. El ensayo
de 60 cuadros validó el camino de software sin OpenCL. Es una
caracterización de reenlace, no aún un perfil estático oficial del
aprovisionador ni una prueba estática ARM32.

Resultados en ``research/media/evidence/``:

* Linux x86-64: 12/12 combinaciones de dos segundos (480p, 720p y
  1080p; 30/60 FPS; HEVC Main/Main 10). La fila de 60 s a 720p30
  conservó 1800 cuadros. Se distinguieron las dos pistas AAC por tonos
  decodificados, y se comprobó una pista WebVTT en el MKV. La ruta
  segmentada codificó 30 segmentos TS; su oráculo rechazó la ausencia
  de uno. Los extremos temporales A/V de cada pista AAC se conservaron en el
  MKV con tolerancia de 25 ms; no mide sincronía perceptual. Las
  métricas del MKV no corresponden a la ruta segmentada.
* QEMU usuario: video de 60 s a 854×480, AVC, 1800 cuadros decodificados
  por objetivo. ARM32: 63.6104 s, 28.297 cuadros/s, RSS de 46,816 KiB.
  AArch64: 56.7309 s, 31.729 cuadros/s, RSS de 49,536 KiB. La carga no
  tiene audio o subtítulos. Es una pasada por objetivo y no cualifica
  tiempo real sobre ARM físico ni en Roku.

En la base ``6f4b3314`` fallaba una comprobación documental que
esperaba 30 incrementos y encontraba 37. Su reemplazo compara
identidad, clase, grupo y estado con el registro canónico sin omitir
archivados, faltantes o duplicados. No concede aceptación.


Ejecutor Linux y campañas ampliadas
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El carril experimental conecta el adaptador BrightScript al ejecutor
``research/media/engine/`` por archivos de una sesión temporal privada.
El ejecutor selecciona sólo el fixture autorizado; la petición no
admite URL o comandos. FFprobe verifica AVC/AAC y los cuadros antes de
emitir el resultado aceptado. Se verifica el retiro del proceso real
antes del nuevo intento y se descartan avisos tardíos por ID y
generación. La integración no comunica con el nodo Video productivo,
no habilita un servicio y no requiere Windows ni Bridge. La
telemetría lee el progreso real de FFmpeg en el directorio privado;
limita la lectura y sólo emite incrementos del 1 al 99 hasta que el
resultado independiente se acepta. No se configura una cuota de disco.

El perfil explícito ``--static`` de
``research/media/build_arm_linux_ffmpeg.sh`` compiló desde fuentes
tanto ARM32 como AArch64 Linux. Deshabilitó OpenCL de x264 y comprobó
ausencia de ``PT_INTERP`` y ``DT_NEEDED`` en FFmpeg y FFprobe. Ambas
parejas arrancaron en QEMU sin sysroot invitado; se decodificaron
60/60 cuadros de la salida sintética de dos segundos. Las huellas son
recibos exactos de esa compilación, no garantía de binarios iguales
al cambiar el prefijo absoluto de construcción.

Una prueba Linux de 60 s, 480p30, comprobó los cuadros de video y PTS
de ambas pistas AAC en 30 segmentos MPEG-TS. Detectó al retirar una
unidad observada de la pista inglesa; el residual máximo fue
15 ticks a 90 kHz (0.167 ms), por debajo del límite de 1 ms de la
rejilla Matroska de la fuente. No se validaron DTS ni sincronía
perceptual en un cliente. La prueba de subtítulos independiente
corroboró selección de idioma, tiempos y contenido SubRip y WebVTT
en Matroska; en la ruta probada de MPEG-TS no se reconocieron
pistas. No se atribuye renderizado o selección de subtítulos en Roku.

El coordinador de verificación local no empaqueta ni publica:

.. code-block:: sh

   sh build/ci/media_experiment_verify.sh /ruta/absoluta/brs
   python3 -B research/media/run_long_synthetic_media.py --seconds 300
   python3 -B research/media/run_long_synthetic_media.py --seconds 600

Las pruebas largas registran 480p30 Main con video sintético en el
host x86-64: 300 s produjeron 9000 cuadros y 150 segmentos; 600 s,
18000 cuadros y 300 segmentos. En ambas se verificó continuidad de
video y el rechazo de un segmento ausente. Las métricas de CPU, memoria y pared corresponden al
paso MKV de software, no al paso TS, a QEMU o a una prueba nativa.
Sus recibos se guardan separados del ensayo de continuidad AAC.
ARM físico, codificación por hardware y Roku físico están NOT_RUN.

Revalidación integrada de continuidad prolongada
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Sobre ``a80f26e8``, el oráculo AAC se ejecutó junto con video en
las filas Linux x86-64 de 300 y 600 segundos. Conservó ambos idiomas
en 150 y 300 segmentos TS, respectivamente. El residual de PTS de
audio fue como máximo 15 ticks a 90 kHz. Se rechazaron un segmento
omitido y una unidad AAC borrada de la secuencia observada. Las
métricas de FFmpeg de la conversión MKV son 8.0985 s y 16.1342 s de
pared, 29.556 s y 57.563 s de CPU y un pico RSS de 71460 y 73124 KiB.
No miden latencia de arranque del motor ni de un dispositivo real.

La campaña independiente de subtítulos generó 300 y 600 eventos por
pista y conservó texto, PTS y duración SubRip en inglés y WebVTT en
español en Matroska. La selección aisló toda la pista española.
No califica transporte MPEG-TS de subtítulos, visibilidad, sincronía
perceptual ni Roku nativo. Las dos poblaciones de prueba se conservan
por separado y no equivalen a una reproducción de cliente de extremo
a extremo.

Confirmación del cierre y la recuperación
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Sobre la base experimental ``a0889293``, tres pruebas con el adaptador
BrightScript y FFmpeg real en Linux reprodujeron transiciones prematuras:
cancelación pasaba a cancelado, liberación a inactivo y recuperación a
ejecución de la siguiente generación sin recibir confirmación del
ejecutor. El adaptador ahora conserva el propietario mientras espera el
evento correspondiente. Confirma cancelación antes de permitir liberar;
sólo acepta el evento de liberación del intento vigente; la recuperación
emite la nueva intención después de ese evento. El ejecutor conserva su
comprobación independiente del predecesor retirado. Si no puede retirar
el directorio temporal por un recurso desconocido, no emite el evento
y el adaptador no permite otra solicitud. Un reintento explícito de la
liberación puede confirmar el cierre una vez resuelto el impedimento.

Se consultaron las referencias privadas ``playlet-0.48.11``
(JobQueueTask, confirmación de disponibilidad antes de reutilizar
trabajadores) y ``dev-doc-v2.0`` (Task, separación de hilos y cuidado
al acceder a archivos persistentes antes de finalizar una operación).
Se aplica el patrón de confirmación y propiedad, no su implementación.
La confirmación pertenece sólo al ejecutor local confiable del arnés;
no autentica mensajes de terceros ni implica ejecución FFmpeg en Roku.
Las evidencias y comandos están en
``research/media/evidence/lifecycle-release-acknowledgement.txt``.

Reducción explícita de resolución en el motor experimental
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El ensayo de software permite reducir por separado las dimensiones
codificadas de entrada y salida, manteniendo la relación de aspecto y
rechazando ampliaciones, dimensiones impares o deformaciones antes de
invocar FFmpeg. No declara AVC compatible a partir de una etiqueta:
FFprobe revisa la geometría y el formato observados de cada salida MKV
y de cada segmento TS. Se conserva el cotejo de cuadros, cadencia,
identidades de ambas pistas AAC y límites de tiempos A/V.

Durante RED se observó que el subtítulo WebVTT cambiaba de PTS 100 ms
a 121 ms al convertir el archivo MKV con audio que empieza en -21 ms.
El ajuste automático del origen desplazaba el subtítulo aun con el
mismo hash y duración. La conversión MKV conserva el reloj original y
comprueba cada paquete de subtítulo por PTS, duración y SHA-256.

El perfil acotado de UHD Main 10 de dos segundos se ejecuta con:

.. code-block:: sh

   python3 -B research/media/run_synthetic_media_matrix.py \
       --seconds 2 --uhd-to-hd

El resultado separado de la matriz histórica fue HEVC 3840x2160 a
30 FPS convertido a AVC 1920x1080 de ocho bits, 60/60 cuadros y dos
tonos AAC distinguibles, con carga útil y tiempo del subtítulo WebVTT
conservados en MKV. La conversión midió 2.8187 s de pared, 6.106 s de
CPU y 331924 KiB de RSS máximo: 0.71 veces tiempo real en el anfitrión.
La prueba de 60 s a menor resolución (320x180 a 160x90) obtuvo 1800
cuadros, 30 segmentos TS y continuidad de ambas pistas AAC, residual
máximo de 15 ticks a 90 kHz; se detectaron el segmento omitido y la
unidad AAC omitida. El resultado del subtítulo corresponde sólo a MKV.
La métrica de pared corresponde a la conversión MKV, no al paso TS.

Se consultó la referencia privada dev-doc-v2.0, nodo Video,
MaxVideoDecodeResolution: describe memoria y resolución de
decodificación, no una interfaz de codificación. Los resultados no
acreditan rendimiento UHD sostenido, aceleración, compatibilidad
ARM, audio audible, subtítulos visibles ni ejecución Roku. No se
incorporan al Modelo B ni al laboratorio productivo.

Perfiles UHD y disponibilidad progresiva
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El ensayo acotado de dos segundos permite seleccionar 30 o 60 FPS
de entrada Main 10 y salidas AVC de 1080, 720 o 480 líneas mediante
las opciones --uhd-fps y --uhd-target-height. El raster de 854x480
es el único caso adicional de reducción de aspecto distinto en
píxeles: debe conservar la proporción efectiva 16:9 por SAR
observada de 1280:1281. Los demás tamaños incompatibles siguen
rechazados; no basta rotular el archivo ni su contenedor.

Los cinco perfiles no ejecutados antes se caracterizaron en software
Linux x86-64. Conservan 60 o 120 cuadros, ambas pistas AAC por tono,
límites A/V y la carga útil y tiempos de WebVTT en MKV. Sólo la
pasada de 30 FPS a 720 líneas superó tiempo real de conversión MKV
(1.311x), sin demostrar rendimiento sostenido o tiempo real en
Roku. Las nuevas pasadas son mediciones exploratorias en un host
compartido; no constituyen una comparación controlada de rendimiento.
El perfil anterior 30 FPS a 1080 líneas se conserva sin repetir.

El arnés progresivo de HLS sintético detectó que la estrategia FPS
por defecto generaba un cuarto segmento de un cuadro adicional.
Con passthrough conservó los 180 cuadros de seis segundos y tres
segmentos TS. Sólo declara candidatos del manifiesto local que
enumera archivos completos publicados vía renombrado temporal,
rechaza rutas externas, enlaces, tags de cifrado e init ajenos al
fixture, y coteja el primer segmento con FFprobe antes de concluir
que existe disponibilidad durante la conversión. En la ejecución con
-re se observó disponibilidad tras 2.256 segundos y salida a los
5.7142 segundos; ambas pistas AAC conservaron su continuidad, con
15 ticks de residual máximo. La segunda corrida canceló al proceso
propio después de decodificar el primer segmento y verificó su
recolección y la eliminación del espacio temporal exclusivo.

La consulta local de SDK (ifDeviceInfo) y Playlet conserva la
distinción entre decodificación anunciada, selección de contenido
y producción de flujos. No se identificó una interfaz documentada
para transcodificar desde un canal Roku. Los wrappers de aceleración
del FFmpeg anfitrión no disponen de nodos de dispositivo observados:
aceleración efectiva, ARM físico y Roku siguen NOT_RUN. No se
alteró el aislamiento de Roku ni se procesó contenido protegido.
Los resultados están en research/media/evidence/ y su alcance es
independiente del producto y de LAB.

Verificación alojada independiente
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El flujo experimental sólo se activa para PR hacia
feature/experimental-media-engine. Comprueba el HEAD de autoría, la
base exacta, ascendencia común única, Git Gate, integridad y limpieza.
El runner Linux estándar usa Node 22.16.0 y npm 10.9.2; restaura brs
0.45.0 desde sus locks verificables, sin scripts de instalación, en un
directorio temporal. Registra las versiones FFmpeg/FFprobe presentes
en el runner y exige que funcionen las pruebas del motor; no acredita
una versión binaria fijada de FFmpeg ni rendimiento ARM.

La orquestación usa permisos de repositorio de sólo lectura; no
persiste credenciales, solicita secretos, empaqueta, despliega, sube
artefactos ni publica. La comprobación local de las guardas y del
contrato del workflow no acredita una ejecución alojada. No sustituye
la validación productiva de develop ni la cualificación física.

Telemetría de duración extendida y verificación del resultado
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

En el ejecutor de fixtures de Linux, la lectura inicial de progreso
dejaba de notificar por completo al superar 64 KiB acumulados de
registros FFmpeg. La lectura ahora toma sólo una cola acotada de
64 KiB, exige dos terminaciones cuando el comienzo pudo quedar
cortado, utiliza un registro terminado y rechaza relojes duplicados
o ambiguos. No adopta archivos indirectos ni especiales. El adaptador
conserva la propiedad del trabajo y el progreso monótono, sin
convertirlo en confirmación de resultado.

Un recibo listo requiere observar los 20 cuadros por segundo,
dimensiones 160x90, AVC de ocho bits y duración esperada del fixture,
junto con una pista AAC mono a 44100 Hz de la duración correspondiente
y un tono de 440 Hz comprobado en PCM decodificado. Los casos negativos
con archivos AVC/AAC realmente decodificables pero de otras dimensiones,
duración o tono ya no se anuncian listos. El rechazo retira los
recursos del proceso propio como antes; no adopta un archivo simbólico
como resultado. Estas comprobaciones verifican un fixture local
específico, no autenticación de un productor externo ni recepción
de multimedia del proveedor.

Con un origen sintético de 120 segundos, FFmpeg produjo 241061 bytes
de registros de progreso. El lector de cola de 65536 bytes recuperó
el último registro continuo a 119816667 microsegundos, sin leer
el archivo completo. Este ensayo no modifica los tiempos de Roku,
no mide red, aceleración o rendimiento físico, y mantiene separado
el contrato de reproducción del proceso experimental de laboratorio.

Campaña sostenida HD con reducción
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Se caracterizó una combinación distinta de las campañas anteriores:
HEVC Main 10 de 1280x720 a 30 FPS, 60 segundos, reducido a AVC
854x480 de ocho bits con SAR 1280:1281. En el anfitrión Linux
x86-64 se observaron 1800/1800 cuadros, dos pistas AAC por tonos,
extremos A/V dentro de la tolerancia de 25 ms y contenido y reloj
de WebVTT conservados en MKV. Los 30 segmentos TS mantuvieron la
geometría y proporción efectiva de salida, continuidad de video y
ambas pistas AAC, con residual máximo de 15 ticks a 90 kHz. Se
rechazaron por separado un segmento faltante y una unidad AAC omitida.

La conversión MKV empleó 7.8481 s de pared, 24.413 s de CPU y
101560 KiB de RSS máximo; su velocidad de 7.645 veces tiempo real
en el anfitrión compartido no representa la codificación TS ni
la latencia progresiva, ARM físico o Roku. Los subtítulos sólo
quedaron acreditados por paquetes en MKV; su renderizado, audio
audible, sincronía perceptual y dispositivo físico siguen NOT_RUN.
El recibo está en research/media/evidence/linux-sustained-main10-720-to-480.json.

Preparación reproducible del resultado, con FFmpeg y FFprobe locales
de Linux:

.. code-block:: sh

   PYTHONPATH=research/media python3 -B - <<'PY'
   from pathlib import Path
   from tempfile import TemporaryDirectory
   from run_synthetic_media_matrix import conversion
   import json
   with TemporaryDirectory(prefix="xpr-sustained-hd-") as work:
       result = conversion("ffmpeg", "ffprobe",
                           (1280, 720, 30, "yuv420p10le"), 60,
                           Path(work), output_geometry=(854, 480))
   print(json.dumps(result, indent=2))
   PY

Verificación de integridad del ejecutor y medición nativa
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

La revisión del ejecutor local encontró tres límites: un reloj
duplicado con uno de sus valores inválido podía pasar la validación,
un archivo QuickTime con pistas idénticas podía ser admitido como MP4
sólo por el nombre, y la sustitución del directorio de intento por un
enlace podía producir una confirmación de cancelación después de
retirar archivos ajenos. Se rechazaron los tres casos en controles
dirigidos. La retirada del hijo mantiene su plazo y utiliza los
identificadores de dispositivo e inode del directorio propio y las
operaciones relativas a su descriptor; una sustitución observada
impide confirmar la retirada. El entorno del arnés sigue restringido
a un directorio padre privado de confianza, no a concurrencia
adversarial de otros procesos del mismo usuario. El perfil MP4
sintético exige la marca isom y abre exclusivamente con el demuxer
MOV/MP4, sin protocolos de red ni referencias externas de datos.

Para cualificar el producto físico, la referencia SDK local
dev-doc-v2.0 documenta mediciones distintas de las del transcodificador:

* Las señales VODStartInitiate/VODStartComplete, generadas por el SO,
  y playStartInfo/timeToStartStreaming del nodo Video permiten medir
  inicio; los eventos state y bufferingStatus separan carga y underrun.
  Los temporizadores de aplicación pueden delimitar solicitudes
  propias. downloadedSegment proporciona datos de descarga de
  segmentos (sin registrar su URL).
* positionInfo informa los tiempos de las últimas muestras de audio y
  video renderizadas. Sólo se comparan dentro del mismo clip y época;
  no constituyen medición perceptual ni extracción de muestras crudas.
  La pista configurada o informada tampoco acredita audibilidad o
  visibilidad de subtítulos.
* CanDecodeVideo y CanDecodeAudio informan capacidades de
  decodificación y deben interpretarse por dispositivo y destino de
  audio. GetUIResolution no informa la capacidad máxima del decoder.
* roAppMemoryMonitor permite observar porcentaje del límite,
  memoria disponible estimada y avisos si el modelo y OS lo
  soportan. BrightScript Profiler puede medir ejecución de código
  propio, tiempo de pared, memoria y conteo de llamadas en campañas
  de desarrollo separadas. No proporciona acceso a fotogramas crudos
  ni acredita rendimiento de un encoder de hardware.

La referencia no documenta un codificador/transcodificador accesible
desde un canal normal. Las mediciones de arranque, memoria, bitrate,
pistas anunciadas y reloj de salida son útiles para la cualificación
de reproducción nativa con fuentes permitidas, no prueban ejecución
de FFmpeg en Roku. El arnés experimental sigue independiente, y
todas las mediciones del dispositivo en esta tarea están NOT_RUN.

Integridad de la publicación progresiva local
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El observador del arnés HLS finito conserva el prefijo publicado
dentro del mismo intento: nombre canónico, duración anunciada y
SHA-256 de los bytes leídos durante la comprobación acotada de
paquetes TS. Las publicaciones deben mantener ese prefijo
acumulativo; después de ENDLIST no se admite otra revisión.
Una observación rechazada no sustituye la identidad conservada.
El proceso experimental se recoge ante un error; no se afirma
recuperación automática del transporte ni autenticación de
un productor externo.

En RED, acortar un EXTINF o redistribuir intervalos (1, 3 y 2 s)
sin alterar cuadros, pistas ni duración total podía pasar la
verificación de la línea temporal decodificada. Se coteja cada
duración con la cantidad observada de cuadros CFR de 30 FPS
del fixture, tolerancia de un microsegundo por representación
decimal, antes de declarar el primer segmento disponible y al
verificar el conjunto. Este oráculo no se generaliza a VFR,
otros muxers, playlists deslizantes ni medios del proveedor.

Una nueva ejecución separada con el origen sintético HEVC Main 10
320x180 de seis segundos y FFmpeg/FFprobe 7.1.6 en Linux x86-64
verificó 180 cuadros AVC 160x90 y tres segmentos con dos pistas
AAC, residual máximo de 15 ticks a 90 kHz. El primer segmento,
ya decodificado, se observó a 2.24 s y el productor terminó a
5.6913 s; CPU 0.835 s y RSS máximo de 42380 KiB del productor.
La corrida cancelada observó el primer segmento a 2.4835 s;
proceso recolectado a 2.651 s y espacio temporal exclusivo
retirado. Son datos exploratorios de un anfitrión compartido,
no mediciones de reproducción del cliente, red o Roku.

Consulta de apoyo: dev-doc-v2.0, nodo Video, downloadedSegment,
CanDecodeVideo y CanDecodeAudio; Playlet VideoPlayer y
VideoContentJob. Son referencias de reproducción y selección,
no una interfaz de codificación o acceso a muestras crudas en
Roku. El cambio permanece en la investigación Linux separada.
Cliente, aceleración, ARM físico y Roku siguen NOT_RUN, sin
instalación, modificación de dispositivo ni dependencia del
producto.

La revisión independiente encontró que cambiar TARGETDURATION
después de ENDLIST podía conservar los mismos registros semánticos
de segmento. El nuevo control fija la huella SHA-256 de los bytes
exactos del manifiesto cerrado; mientras crece, sólo exige que se
conserve el prefijo admitido. RED/GREEN 3c098a04/53a58dbe,
14/14 pruebas progresivas y recibo de la nueva corrida separado
en research/media/evidence/linux-progressive-endlist-identity.json.
No se atribuye al dispositivo ni al corte productivo.


Continuidad AAC antes de disponibilidad inicial
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

El primer segmento acreditaba 60 cuadros AVC y dos pistas AAC no
vacías, pero no sus PTS internos. Una recodificación sintética en
Linux conserva los 60 cuadros, los dos idiomas y un hueco interior
real en el audio español. RED be3ee6c2: 14/15 controles; la nueva
prueba esperaba rechazo y la disponibilidad se aceptaba. GREEN
47bd56ea: 15/15. Se reutiliza el oráculo de reloj de AAC 48 kHz,
1024 muestras por unidad, tolerancia 90 ticks a 90 kHz, antes del
recibo de disponibilidad, también en el recorrido cancelado.

En una nueva corrida HEVC Main 10 → AVC en Linux x86-64 con
FFmpeg/FFprobe 7.1.6, ambos recorridos verificaron residual AAC
inicial de 15 ticks. La salida completa conservó 180 cuadros y
tres TS, residual final de 15 ticks; disponibilidad 2.193 s y
fin 5.8599 s. Cancelación en otra corrida: disponibilidad
2.0497 s, proceso recolectado 2.2175 s, espacio propio retirado.
CPU 1.716 s y RSS máximo 42624 KiB del productor de la corrida
completa; no extrapolar a otro anfitrión. Recibo separado
research/media/evidence/linux-progressive-first-aac-continuity.json.
No acredita sincronización entre pistas, audio perceptible,
latencia de cliente, aceleración, ARM físico o Roku. No se
modifica el producto ni se genera instalable.


Cobertura AAC del intervalo inicial
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Dos mutaciones FFmpeg dejan 60 cuadros AVC y dos idiomas AAC con
cadencia continua, pero recortan el principio o final de la pista
española. RED fb24e866 reproduce los dos falsos positivos. La primera
corrección 639cc76a pasa 16/16 controles dirigidos, pero el ensayo
progresivo real falla: el audio copiado de MKV inicia 2999.97 ticks
antes del video y termina 1305 ticks después, por lo que sí cubre
el intervalo. RED ae969120 conserva este rechazo incorrecto.

GREEN 18b4233f mantiene la tolerancia de 2250 ticks (25 ms) de
cobertura faltante al principio o al final, sin confundir solape con
ausencia de audio. Se conservan las exigencias de cadencia y roster.
Las 17 pruebas dirigidas pasan, incluidos ambos recortes y la nueva
prueba real del solape. Este criterio es de cobertura del fixture
CFR/AAC, no una medición de sincronización perceptual.

Nueva corrida separada en Linux x86-64: 180 cuadros, tres TS y
residual AAC inicial y final de 15 ticks. Disponibilidad 2.3916 s,
fin 5.733 s, CPU 1.61 s y RSS máximo 42448 KiB del productor
completo. En la corrida cancelada, disponibilidad 2.3232 s y
fin 2.6905 s; se recoge el proceso y libera el espacio propio en
ambos casos. Se conservan tanto el fallo intermedio como las
observaciones y la corrida final en
research/media/evidence/linux-progressive-initial-aac-coverage.txt
y .json. No se repiten las campañas 300/600 s en este incremento.
Cliente, hardware, ARM físico y Roku físico NOT_RUN; sin cambio
productivo, instalable o aceptación otorgada.
