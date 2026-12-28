Casos de referencia adaptados a Roku
====================================

Dirección identificó casos en Hydra webOS 3.1.182 y patrones en
Windows, Jixen, macOS e Hisense. Los nombres de pruebas webOS sirven
como índice de escenarios; no son resultados ni se ejecutaron contra
Roku. En el cotejo de Dirección, macOS y webOS comparten 215 de 225
rutas comunes byte por byte e Hisense declara una derivación de webOS.
Se tratan como variantes de una familia, no como cinco corroboraciones
independientes. No se importan sus clientes, servicios ni datos.

Matriz de correspondencia
-------------------------

Los ejecutores de la tabla están bajo build/roku-only/, salvo donde se
indica otra ruta. Las pruebas con dobles ejercen rutinas propias; las
de lazo local verifican medios sintéticos con FFmpeg. Ninguna sustituye
ejecutar el nodo Video en Roku físico.

.. list-table::
   :header-rows: 1
   :widths: 29 42 29

   * - Caso referido por Dirección
     - Verificación Roku
     - Límite pendiente
   * - live-start-watch
     - node/run_live_startup_recovery.mjs y
       node/run_live_recovery_transition.mjs. Un observador rechazado
       cierra el relevo en vez de dejarlo pendiente.
     - Tiempo real al primer cuadro y sonido.
   * - live-freeze-report
     - tests/roku/native/test_live_trace.py verifica continuidad,
       huecos y atribución de señales en trazas sintéticas.
     - Probar imagen congelada con estado playing en el dispositivo.
       Una etiqueta o una pausa de eventos no basta.
   * - live-source-gap
     - node/run_manifest_gap_refresh.mjs y node/run_warm_live_terminal.mjs
       cubren ventanas con huecos y rutas autorizadas.
     - Secuencia de eventos, imagen y audio en el equipo.
   * - live-segment-resume
     - hls/run_direct_media.mjs verifica 48, 24 y 48 cuadros en HLS/TS:
       segmento presente, HTTP 404 y restauración con SHA y PTS iguales.
     - La restauración usa un sondeo nuevo, no el mismo nodo Video.
   * - live-409-diagnostics
     - Un HTTP 409 sintético se presenta como conflicto HTTP,
       distinto de falta de conexión o cuerpo inválido.
     - No se acreditó un conflicto de sesión específico del proveedor
       ni se cambió la política de reintentos o recuperación.
   * - live-replaced-channel-scenario
     - node/run_live_channel_notice.mjs y
       node/run_live_warm_origin_retry.mjs comprueban el rechazo de
       avisos retirados con fuentes y eventos controlados.
     - Falta el orden de SceneGraph en el dispositivo.
   * - section-shelf
     - node/run_vod_partial_page.mjs y node/run_search_result_owner.mjs
       cubren propiedad, paginación y conservación. Una fila de
       restricción malformada no descarta sus hermanas válidas.
     - Catálogo, foco y alcance de datos autorizados en Roku físico.
   * - vod-decode-reopen
     - node/run_direct_vod_retry.mjs y node/run_vod_watchdog.mjs ejercen
       retiros, selección y movimientos del intento vigente.
     - Imagen/audio después de reabrir y saltar en el dispositivo.
   * - vod-failure-log
     - node/run_vod_error_codec.mjs (history-green) verifica el campo
       en memoria de ocho fallas VOD terminales. Conserva código y
       etapa, sin motivos libres, URL, títulos, cuentas ni encabezados.
     - No es un informe integral de Live, Portal o CDN; no persiste
       datos ni se atribuye cobertura física.
   * - real-duration
     - node/run_vod_duration_owner.mjs y node/run_vod_duration_revoke.mjs
       verifican el dueño del dato de duración.
     - Duración real conforme al contenedor, pista y dispositivo.
   * - support-report
     - node/run_portal_setup_ownership.mjs distingue respuesta inválida
       de falta de conexión sin alterar la política de reintentos.
     - Confirmar diagnósticos con proveedor autorizado y datos mínimos.
   * - player-menu
     - node/run_player_menu_rows.mjs y node/run_live_remote_navigation.mjs
       verifican opciones y modo de navegación.
     - Foco, orden y apariencia nativos con control remoto.

Aplicación de los patrones
--------------------------

Se preservan los límites existentes de catálogo, sesión, transporte
y reproducción. La renovación conserva al dueño de la solicitud;
la selección multimedia no transforma un rechazo en una ruta
alternativa de acceso. Registrar inicio efectivo requiere movimiento
bajo el mismo intento tras cualquier salto y, para aceptación física,
cuadro y sonido. Los flujos de Windows y Bridge siguen separados de
Roku autónomo. No se incorpora un proxy de otra plataforma.

El siguiente paso es verificar comportamiento físico en una revisión
y ZIP admitidos: inicio y cambio de canal, pérdida y retorno de un
segmento, reanudación VOD y navegación. La matriz complementa
:doc:`recovery-verification` y no autoriza construcción o instalación.

Capítulos, catálogo y resolución autorizada
------------------------------------------

Jixen (service/provider.js) y Hydra webOS (magis.js y fidelity/js/app.js)
distinguen la lista de capítulos recibida en simpleProgramList de
las referencias de temporadas en sameSeasonSeriesList. La primera
aporta identidad de contenido, título y seriesNumber; la segunda,
contentId y seasonNumber de cada temporada. No son listas de episodios
equivalentes. Roku muestra el número de capítulo recibido sin usarlo
para agrupar temporadas. Al seleccionar una referencia, solicita
el detalle por ID de temporada y conserva los capítulos ya cargados
en la ficha. Retira una solicitud al cambiar o volver; una respuesta
retirada no cambia los capítulos ni su selección. El capítulo y su ID
de temporada se entregan por separado a reproducción. La restauración
de foco nativo y la respuesta del proveedor no se cualificaron.

La ficha puede recibir sinopsis, arte, duración y calidad declaradas.
El póster heredado de la serie no es arte propio del capítulo; una
duración declarada no equivale a una medición del reproductor. Las
pistas y variantes pertenecen a la resolución del episodio, no al
catálogo; el progreso de visualización pertenece al historial local.

Los avances locales separan Favoritos de una caché válida de
categorías remotas, una respuesta Portal incompleta de un rechazo
explícito y un refresco HLS truncado de un final válido. La reanudación
de VOD en cero conserva un plazo acotado sin extenderlo por avisos
duplicados. Estos controles no acreditan disponibilidad del proveedor
ni continuidad de audio e imagen en Roku físico.

La frontera de resolución Vivo/VOD debe preservar hasta PlayUrl el
par URL y encabezados, el formato y la propiedad del intento. La URL
sola no identifica una ruta. VOD ya actualiza el índice al reintentar
y toma la extensión reconocida de la ruta exacta antes que el formato
planeado. Queda una prueba compuesta capítulo a PlayUrl y la
equivalencia de una alterna de Vivo con avisos retirados. Mantén
separadas las políticas de acceso y recuperación y no fuerces Bridge.

Formato declarado y formato efectivo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Jixen separa encodeFormat de videoFormat en service/provider.js
(trackSummary, mediaScore y resolve). Hydra webOS hace lo mismo en
magis.js. Ambos usan TS cuando el proveedor declara ts y, en la otra
rama, construyen una ruta MP4. El MIME se deduce de esa elección.
No es un análisis de contenedor ni una medición del códec efectivo.
Las sondas canPlayType en js/app.js y fidelity/js/app.js incluyen
AVC con AAC-LC en MP4, HEVC en MP4 y HLS como casos distintos.

Para diagnóstico en Roku conviene distinguir cuatro datos:

* Declaración del proveedor: códec y contenedor son campos distintos.
* Transporte: HLS entrega una lista y segmentos, que pueden usar
  MPEG-TS o fMP4. MP4 progresivo usa un archivo, con rangos HTTP
  cuando el servidor los admite.
* Evidencia de la fuente: MIME, estructura de manifiesto o bytes
  aportan señales distintas. Si discrepan, registra cuál se vio;
  un nombre de ruta o MIME por sí solo no confirma decodificación.
* Resultado: registra la variante elegida y confirma avance, imagen
  y audio en el dispositivo. No atribuyas AAC a toda variante AVC
  ni uses un códec fijo por modelo de Roku.

Mantén las pruebas con medios sintéticos y no traslades al canal
las reglas de rutas alternativas de los clientes de referencia.

El sondeo de códec de un máster HLS conserva una etiqueta sólo si
las variantes con URI declaran un códec de video uniforme. No copia
tokens encontrados en URL, HTML o listas de cuadros I. Ante un
máster mixto, no inventa una etiqueta ni altera la selección de
reproducción. La cuadrícula no repite indefinidamente el sondeo de
un título sin evidencia dentro del mismo contexto.

Cotejo privado por etapas
-------------------------

El monitor existente de tests/roku/native lee la consola sin
archivarla y conserva únicamente campos de una lista permitida.
La marca XPR_VOD_TRACE separa estas observaciones:

.. list-table::
   :header-rows: 1
   :widths: 20 45 35

   * - Etapa
     - Dato permitido
     - Qué no demuestra
   * - detail
     - Presencia de description y synopsis utilizables en el detalle,
       alias elegido, origen (detalle o catálogo) y conteos de filas.
     - El idioma no se deduce del nombre del campo. No se archiva texto.
   * - season
     - Resultado de la solicitud vigente y episodios recibidos/admitidos.
     - La lista no acredita el catálogo completo del proveedor.
   * - cdn
     - Estado HTTP y clase MIME de la sonda existente.
     - Un HEAD aceptado no acredita segmentos, pistas ni decodificación.
       Un rechazo 401/403 no se convierte en una alternativa de acceso.
   * - handoff
     - Códec declarado por la variante y formato solicitado a Video.
     - El formato solicitado no es una lectura del contenedor.
   * - video
     - Estado y familias de códec observadas en el nodo Video vigente.
     - Playing no demuestra avance, imagen visible ni audio audible.

Usa una película (caso A) y un episodio (caso B) de acceso autorizado.
Haz una captura separada para cada caso, desde antes de abrir su ficha.
Anota imagen, audio y dos posiciones crecientes como observaciones
independientes. No infieras el idioma, el origen de una alternativa o
la causa de un error a partir de una etapa que no emitió datos. Marca
esa etapa NOT_RUN. Si revisas la misma entrada con FFprobe sobre medios
de prueba autorizados, mantén su resultado separado del nodo Video.

La captura física requiere un ZIP instrumentado e instalado con
autorización específica, su SHA-256, recibo Git y registro compatible
con el verificador del monitor. Un bundle de código no cumple ese
requisito. Por ahora el monitor no tiene registrada la versión 2.0.57;
no desactives esa protección ni uses el ZIP de otro laboratorio.
Cuando esté admitido el artefacto, desde PowerShell en Windows::

   $version = '2.0.57'
   $zip = Read-Host 'Ruta del ZIP privado ya admitido'
   py -3 -B .\tests\roku\native\run_native.py verify --archive "$zip" --version $version
   if ($LASTEXITCODE -ne 0) { throw 'ZIP no verificado; no inicia la captura' }
   $env:XPR_ROKU_IP = Read-Host 'IPv4 privada del Roku de pruebas'
   $run = Join-Path $env:TEMP ('xpr-vod-' + [guid]::NewGuid())
   py -3 -B .\tests\roku\native\run_native.py monitor --archive "$zip" --version $version --seconds 90 --out "$run"
   Remove-Item Env:XPR_ROKU_IP

El monitor no instala, abre ni opera el canal. En modo --console-only
no consulta ECP y no mide avance por esa vía. Si se pierde la consola,
el resultado queda en revisión. Comparte sólo el informe depurado y
la observación manual A/B; no adjuntes consola íntegra, capturas,
encabezados, IP, enlaces, credenciales o nombres de títulos.


DirectPlay: capacidad y resultado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Un Roku Express de la familia 3930 se caracteriza hasta 1080p según
las especificaciones de hardware de Roku. Eso es un máximo, no una
garantía por archivo; aplica además la capacidad de la combinación
de perfil, nivel, contenedor y audio. La clasificación de fuentes
sintéticas AVC/AAC estéreo en MP4, HLS/TS, HLS/fMP4 y TS progresivo se
ejerció en BrightScript. FFmpeg/FFprobe se usan sólo en el arnés de lazo
local; no forman parte del canal ni autorizan una instalación.

CanDecodeVideo permite consultar el formato declarado en el equipo.
CanDecodeAudio requiere evidencia específica de códec y canales de
la pista. availableAudioTracks no garantiza esos datos por candidata;
audioFormat describe la pista activa. No se trasladan esos atributos a
otra pista ni se rechaza una pista desconocida. Registra por separado
la compatibilidad consultada y la imagen o el sonido observados. La
consulta de audio queda pendiente cuando no existen insumos fiables
por pista. No se debe reutilizar una respuesta de otra reproducción ni
de otra salida de audio.

Metadatos que no coinciden
~~~~~~~~~~~~~~~~~~~~~~~~~

Un MIME observado de HLS frente a una ruta con extensión MP4 queda
registrado por separado. El sondeo no afirma haber leído los bytes.
Un MIME genérico no descarta una ruta y un rechazo 401 o 403 no
explora CDNs alternos. En la construcción de intentos, una ruta que
ya usa HTTPS no se duplica. Una variante de contenedor sólo cambia
el sufijo del camino previsto, no parámetros, fragmentos ni sus
encabezados. Dos entradas autorizadas pueden tener una URL idéntica
sin compartir el contexto HTTP: se conservan sus índices separados.

En audio, una lista con el tamaño esperado no demuestra que conserve
el orden de las pistas declaradas. No se aplica la preferencia por
posición hasta corroborar la correspondencia con un idioma explícito;
si aparece una pista identificada más tarde, puede aplicarse entonces
la preferencia. Esto no consulta ni supone el códec de una pista
candidata. En Series, la ficha recuerda el capítulo seleccionado por
ID dentro de cada temporada cargada. El foco nativo y la respuesta
real del proveedor siguen pendientes.

Para bytes MP4 parciales, el sondeo sólo atribuye AVC o HEVC si
encuentra la estructura ISO-BMFF, la entrada de muestra de video
y su caja de configuración compatible. Un prefijo truncado o con
moov fuera de los bytes recibidos queda desconocido. La detección
MPEG-TS por PAT/PMT no se sustituye. Se verificó también un MP4
silencioso sintético con fast-start y el sondeo productivo; no se
ejecutó el nodo Video en el dispositivo.

Playlet y los límites de la detección
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En Playlet 0.48.11, VideoPlayer.xml extiende el nodo Video de
SceneGraph. VideoContentJob.bs selecciona una fuente multiplexada o
la representación adaptativa; HlsRouter.bs y DashRouter.bs pueden
servir manifiestos, y Video obtiene los recursos indicados. Esta
ruta revisada no implementa un decodificador ni cambia el códec del
video. La integración local de manifiestos no equivale a FFmpeg.

Como contraste arquitectónico, ``VideoPlayerDev/README.md`` documenta
otro componente de Playlet, distinto del ``VideoPlayer.xml`` anterior.
Su coordinador posee las interacciones con el nodo; las decisiones
puras viven por separado y los elementos visuales proyectan campos
escalares sin decidir el transporte. ``VideoPlayerDev/tests/VideoPlayerDevSeam.spec.bs``
ejecuta el coordinador real con un dispositivo simulado. Eso demuestra
qué frontera prueba la suite, no que el proyecto se desarrollara con TDD.
En ``VideoFeed``, ``FeedLoadState.bs`` enumera los estados de carga y
``VideoRowList.bs`` los consume junto con los eventos de foco y selección.

Se revisó la copia autorizada ``playlet-0.48.11.tar.gz``, SHA-256
``02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca``,
bajo ``playlet-lib/src/components``. En XuperTV, estas referencias orientan
pruebas sobre los límites existentes de ``VideoPlayer``,
``VodVariantRecovery``, ``VodSourceProbe`` y el dueño de catálogo en
``HomeScreen``. El criterio es comprobar decisiones y propiedad mediante
dobles sin atribuir decodificación física. No se incorpora código,
dependencias ni componentes de Playlet.

XuperTV distingue el protocolo del origen y el contenedor observado
en un recurso. Un manifiesto HLS se entrega como HLS incluso si
sus segmentos son MPEG-TS; EXT-X-MAP indica inicialización y no
basta para llamar fMP4 a los segmentos. Un rango con PAT/PMT
coherentes puede aportar evidencia de MPEG-TS; cajas de archivo e
inicialización o fragmento aportan evidencia ISO-BMFF. Un prefijo
incompleto queda sin clasificar. La evidencia de la sonda se emite
sólo para la ficha en primer plano si su sonda existente se ejecuta;
no se abre una transferencia adicional y un título con dato en
caché puede no emitirla.

Si se reintenta una URL sin extensión reconocida, la pista de tipo
que dejó el sondeo permanece asociada al mismo índice e intento.
No se copia a otra ruta ni se toma el sufijo de un segmento como
formato del manifiesto.

El arnés de lazo local copió pistas AVC/AAC desde MPEG-TS a MP4
fragmentado. El contenedor cambió; se conservaron los códecs y los
48 cuadros decodificados por FFmpeg fueron idénticos. Esto caracteriza
la diferencia entre remultiplexar y transcodificar. No agrega FFmpeg
al canal ni demuestra HEVC compatible o reproducción física.

Integridad del rango y propiedad de la alternativa
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Un HTTP 206 no basta para interpretar un prefijo. El sondeo compara
el rango pedido con un solo Content-Range, comprueba el tamaño del
archivo temporal antes de leerlo y vuelve a verificar la cantidad
de bytes obtenida. Sólo admite un intervalo corto cuando el total
demuestra el fin del recurso. Un total desconocido es válido para
el intervalo exacto. Se rechazan duplicados, codificación distinta
de identity y respuestas explícitas que no son medios. Ante una
inconsistencia, la evidencia se queda como desconocida; no se bloquea
DirectPlay. El control del tamaño anterior a la lectura limita el
uso de memoria, no una descarga ya escrita por roUrlTransfer.

El arnés reproduce diez respuestas mediante HTTP de lazo local
y pasa sus encabezados al mismo validador de BrightScript. El
sondeo conserva los parámetros y fragmentos al formar una variante
sintáctica MP4. El lector de fragmentos fMP4 comprueba todas las
cajas hermanas antes de atribuir la estructura.

Una alternativa conserva su índice y contexto HTTP y no hereda el
MIME de la anterior. Para una URL sin extensión que no fue sondeada,
se usa el formato planeado; aún falta un sondeo compartiendo el
plazo vigente, sin volver a las rutas agotadas ni evadir 401/403.
Las pruebas no declaran compatibilidad de Roku físico.

Plazo de recuperación de VOD
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Un candidato alterno sin extensión no debe adoptar el MIME de la
ruta fallida. La recuperación comparte un reloj monotónico para
sondear alternativas de la selección vigente: al crear una Task,
se le pasa sólo el saldo y se comprueba el vencimiento de nuevo
al recibir su respuesta. La URL, el nodo, la generación, el intento
y el índice deben seguir correspondiendo. Una ruta de extensión
reconocida conserva la entrega directa. Un 401/403 observado en
el transporte termina la recuperación; no se deduce un rechazo
HTTP de un código aislado del nodo Video.

Después de buffering, un aviso playing sin avance no confirma
recuperación. El plazo se conserva durante estados repetidos y
se retira al confirmar movimiento del reproductor vigente. Si
hay un salto deliberado mientras ese plazo está activo, la primera
posición de aterrizaje no cuenta como avance. Pausar conserva su
regla de retiro. Estas comprobaciones usan temporizadores y eventos
controlados y no califican el orden nativo ni las señales de imagen
y audio del dispositivo.

El saldo de seis segundos se comparte al cambiar de índice o de
variante nativa. Agotado ese saldo, no se abre otra sonda opaca,
pero se conserva una ruta directa con formato explícito. El ciclo
se cierra sólo con dos posiciones crecientes del intento vigente,
sin contar una primera notificación o el aterrizaje de un salto;
una interrupción posterior puede iniciar otro ciclo.

La primera Task de sondeo y la Task de una alternativa sin extensión
tienen un Timer exterior de una sola ejecución. El sondeo inicial
usa su propio plazo; las alternativas comparten el de recuperación.
Si la Task no publica, el Timer retira dueño y observadores; una
respuesta encolada no reabre la tarea. El diálogo distingue el
tiempo agotado antes de instalar Video del tiempo de una alternativa
y de un buffering prolongado. Un rechazo
401/403 ya publicado conserva autoridad. Cuando no puede registrarse
el Timer, no arranca la Task: sólo se conserva una ruta directa
explícita o se termina la espera. El reloj no se amplía al rearmar
un aviso temprano. Este alcance no supone el orden físico de
SceneGraph ni cubre un bloqueo completo de su hilo de interfaz.

Encabezados MIME repetidos
~~~~~~~~~~~~~~~~~~~~~~~~~~

El sondeo VOD lee el arreglo de encabezados, que conserva las
repeticiones. Si dos valores discrepan, si vienen combinados o no
se pueden interpretar, conserva el formato observado como desconocido.
Valores equivalentes después de normalizar siguen siendo útiles.
HTML o JSON inequívocos se descartan y el rechazo 401/403 se decide
antes de interpretar MIME. Esto no amplía el número de solicitudes.

Clasificación HLS, catálogo y cronología VOD
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* El máster HLS con el atributo CODECS repetido no declara AVC por
  inferencia. La clasificación conserva la incertidumbre en lugar de
  adjudicar compatibilidad por una etiqueta ambigua. La prueba dirigida
  reprodujo dos fallas en RED y verificó doce controles en GREEN.
* La carga de temporadas descarta identificadores repetidos antes de
  pedir datos y conserva el grupo cargado. La prueba dirigida reprodujo
  dos fallas en RED y verificó quince controles en GREEN; no mide
  renderizado ni transporte de catálogo en Roku.
* La cronología del monitor reconoce un intento VOD con formato
  desconocido o Smooth y distingue la frontera con Vivo. Tres
  aserciones fallaron en RED; la suite del monitor verificó cien
  controles. Reconocer el intento no acredita imagen ni audio, y no
  equivale a medir el decodificador.

Estos resultados son locales y no se suman a las campañas nativas.
La observación física de la reproducción permanece pendiente.

* El sondeo VOD descarta HTTP 204 y 205 sin representación y conserva
  el código original en la traza. No bloquea otra ruta y no cambia el
  tratamiento de 401/403. La prueba con dobles HTTP pasó de seis
  controles aprobados y cuatro fallidos a diez aprobados.
* Durante la preparación de otra fuente VOD, las pistas manuales del
  reproductor anterior no cambian el audio ni reinician un flujo TS.
  Con la fuente instalada se conserva la selección manual. La prueba
  dirigida pasó de once controles aprobados y tres fallidos a catorce
  aprobados; no ejerce el decodificador ni Bridge.

Controles locales de entradas ambiguas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* En HLS, una etiqueta AVC con sufijo malformado no acredita AVC.
  La prueba dirigida verificó 14 controles; no demuestra compatibilidad
  con el decodificador del dispositivo.
* Portal no anuncia un reintento si no pudo registrar el temporizador.
  Se verificaron 11 controles locales de esta transición.
* La ficha inicial omite los episodios restringidos de la misma forma
  que la vista por temporada. Se verificaron 13 controles locales con
  datos sintéticos.
* El menú de audio no asigna un idioma por posición si el inventario
  contradice la correspondencia. Se verificaron seis controles locales;
  no se observó audio físico.

Estos controles no se suman a campañas nativas ni cierran criterios
pendientes de cualificación física.

* Al reutilizar Video, la posición anterior puede quedar en un valor
  distinto de cero. Ese valor no termina el plazo de inicio ni se
  guarda como punto de reanudación del intento nuevo. El caso dirigido
  pasó de once controles aprobados y tres fallidos a catorce
  aprobados; incluye el reinicio de posición seguido de avance.
  El doble no establece el orden de los eventos en el equipo.
  También se verificó que, si el aviso de posición llega antes de
  procesar playing con una reanudación pendiente, se conserva el
  plazo hasta que la posición avanza después del salto.

Verificación local de respuesta y propiedad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Una respuesta HTTP 200 se identifica como vacía por Content-Length
  sólo cuando el valor es inequívocamente cero y no hay Transfer-Encoding.
  La prueba dirigida verificó 12 controles.
* Al entrar en una temporada vacía se conserva el foco. La prueba
  dirigida verificó 16 controles de navegación.
* El retiro de subtítulos nativos se limita al estado que pertenece al
  intento, sin modificar el ajuste global. Se verificaron 14 controles.
* Portal no ejecuta una renovación si no logró registrar todos sus
  observadores. Se verificaron 21 controles.
* Un salto manual no confirma el arranque. La posición de aterrizaje no
  basta: debe observarse avance posterior. Se verificaron 15 controles.

Los conteos son locales y corresponden a sus pruebas dirigidas. No
acreditan ejecución física, aceptación ni construcción de un paquete.

Retorno desde Ajustes y cambio directo de subtítulos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* La comprobación de Atrás en Ajustes todavía esperaba cancelar el
  sondeo de Bridge retirado al adoptar la configuración autónoma. Se
  verifican ahora la pulsación, la liberación y una segunda salida
  sin trabajo de Bridge. El arnés de retorno enlaza la implementación
  vigente de búsqueda paginada; verifica recuperar el foco y no lanzar
  consultas automáticamente al volver de Ajustes.
* El atajo VOD para cambiar subtítulos no inicia otra carga mientras
  se prepara una fuente. Al cambiar de nativos a SRT, usa la misma
  transición que el menú en vez de dejar ambos modos activos. Se
  reprodujeron dos fallas ante dobles; las 15 comprobaciones pasaron
  con la corrección. No se verificó decodificación ni Roku físico.

Rutas de recuperación antes del primer avance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Cuando una ruta directa agota el plazo sin avanzar y quedan otras
  rutas de la misma variante, se retira el intento anterior antes de
  evaluar la siguiente. Se usa el sondeo acotado existente sin
  incorporar Bridge. El doble reproduce un relevo síncrono y confirma
  que el aviso retirado no detiene el sucesor ni solicita otra ruta.
* Una respuesta afirmativa que llega al vencer el sondeo no confirma
  el formato; la clasificación inconclusa conserva las reglas de
  recuperación. Un rechazo de acceso tardío no abre otra ruta.
* Una lista HLS con etiquetas de máster y de segmentos mezcladas no
  acredita el códec anunciado. El diagnóstico de inicialización
  permanece separado.

Los controles dirigidos verifican decisiones sobre dobles y no
acreditan ni reproducción física ni acceso a contenido real.

Posición ausente y controles durante la recuperación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Un aviso de reproducción cuya posición aún no está disponible
  no confirma el arranque. Se conserva el plazo y, al vencer, se
  evalúa la siguiente ruta nativa. Cuatro fallas reproducidas pasan
  en el arnés con dobles.
* Mientras cambia una fuente VOD, el menú de subtítulos sólo ofrece
  apagarlos. Las solicitudes anteriores de pistas nativas o SRT no
  se aplican. El menú vuelve a ofrecer ambas al instalar la fuente.
* Una página de búsqueda que repite series ya vistas y trae un grupo
  de películas malformado no se toma como final del catálogo. Se
  conserva el foco y se puede reintentar esa página. Una repetición
  bien formada sí termina la consulta.

No se acredita salida de imagen, audio ni subtítulos en Roku físico.

Zona de subtítulos SRT y presentación del catálogo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* El texto SRT dibujado por la aplicación cambia de posición cuando
  se muestra la barra VOD. La prueba verifica que quede encima de
  la portada y los controles y vuelva a su posición original al
  ocultarlos. No cambia los subtítulos nativos ni su sincronización.
* Las tarjetas de apariencia deportiva no demuestran una clasificación
  errónea. Películas y Series piden columnas distintas, y el resultado
  sólo cambia cuando responde la solicitud vigente. No se ocultan
  títulos por su imagen o nombre ni se presume un género.

Variantes HEVC en Roku Express y límite de Bridge
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección informó que las fuentes marcadas HEVC 4K no arrancaron en
LAB-0004. Roku documenta 1080p como límite de reproducción para
Express 3930X/3930EU en sus
`especificaciones de hardware <https://developer.roku.com/dev/docs/hardware>`_.
No se deduce la capacidad de decodificación de la resolución de
salida HDMI. El control local distingue codec, altura declarada y
evidencia de los perfiles consultados; una respuesta ambigua no
equivale a rechazo.

* La selección de Roku da prioridad a una variante compatible
  conocida. Si la opción 4K no es compatible y no hay otra elegible,
  muestra el aviso específico sin iniciar un intento nativo.
* El menú no ofrece la variante descartada como seleccionable y
  conserva las variantes de compatibilidad aún no confirmada.
* Bridge aplica una caja máxima 1920×1080 en los dos ejes, con
  dimensiones pares, sin ampliar material más pequeño. La ruta
  software de FFmpeg convirtió fixtures HEVC 3840×2160 a 1920×1080
  y 4096×2160 a 1920×1012, con H.264 y AAC cuando hay audio.

Los fixtures no acreditan disponibilidad del proveedor, encoders de
hardware, Bridge en Windows ni reproducción física de estas variantes.
LAB-0004 conserva sus bytes y su alcance histórico.
