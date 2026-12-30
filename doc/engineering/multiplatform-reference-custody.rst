Custodia reproducible de referencias multiplataforma
====================================================

El inventario ``multiplatform-reference-inventory.json`` fija la ruta
canónica de Library, el rótulo o metadato de versión, el tamaño y el
SHA-256 medido al recibir los originales. No confundir la versión del
aplicativo incrustado en el ZIP macOS con una versión de su contenedor.
La ausencia de una etiqueta de revisión del proveedor no se subsana
adivinando un commit: el SHA identifica los bytes exactos.

Procedimiento
-------------

#. Listar ``Roku/References`` con Library y guardar el resultado completo y
   sin modificaciones en un espacio autorizado.
#. Desde la raíz del repositorio, ejecutar
   ``python -B .agents/tools/roku/reference_custody.py plan <lista.json> <destino-relativo>``.
   Enviar ese JSON al mecanismo oficial de descarga en la computadora
   seleccionada. No obtener ni guardar enlaces de descarga temporales.
#. Ejecutar
   ``python -B .agents/tools/roku/reference_custody.py restore <custodia-privada> --incoming <destino>``.
   La custodia debe estar fuera del árbol Git. Conserva objetos originales
   y fuentes seleccionadas por SHA. Los binarios y recursos no fuente no
   forman parte de la extracción analítica.
#. Sin repetir la transferencia, volver a ejecutar ``restore <custodia-privada>``.
   Se verifican los cinco originales y las fuentes extraídas. En otra
   computadora o si no persiste la custodia, repetir desde Library sin
   pedir otro adjunto. Una versión o digest diferentes no reemplazan el
   original en silencio.

Separar faltante en la lista, denegación de autorización de materialización,
error de transferencia, discrepancia SHA, extracción y custodia. Si Library
omite o niega una entrada, no saltar su decisión usando enlaces alternos.
Los árboles no se importan, compilan ni se ejecutan. No contienen artefactos
de liberación de XpertvPortRoku y no se incorporan a sus bundles.

Contraste verificado
--------------------

* Jixen ``service/provider.js``, Hisense ``server/upstream/catalog.cjs``
  y ambos árboles ``magis.js`` (webOS y la app incluida en macOS)
  distinguen el formato de video declarado y la codificación, y eligen
  entre TS y MP4 para VOD. No fijan por sí mismos el códec efectivo del CDN.
* Windows ``XuperCore/Catalog.cs`` contempla HLS para TV en vivo y un
  contrato de VOD con destino TS. No se infiere el códec de esas rutas.
* Hisense ``server/remux.mjs`` copia video; conserva AAC compatible o
  convierte el audio seleccionado a AAC estéreo. Es procesamiento del
  servidor de referencia con MP4 fragmentado. No es un motivo para exigir FFmpeg a Roku.
* El código de otros clientes es evidencia de sus rutas, no una medición
  de disponibilidad Portal/CDN, capacidades de Roku ni conformidad de C06.

Catálogo y diagnóstico
---------------------

Jixen separa la clave de columna y página, la respuesta visible y la
renovación en segundo plano. También distingue al dueño vigente de la
solicitud. Esto orienta el diseño; no acredita que una página retenida
sea completa. En Roku el total ausente se trata como desconocido, no
como cero: el usuario puede pedir otra página sin barrer el catálogo.
No se copian plazos, rutas ni mecanismos externos de la referencia.

Para el diagnóstico del reproductor, la separación entre inicio y fin
de buffering y el retiro del intento anterior son patrones aplicables.
Los registros futuros deben contener códigos y conteos, no direcciones
de medios, credenciales ni texto libre extraído de respuestas.

Foco y acciones en TV
---------------------

Jixen distingue reposo, selección y foco mediante relleno, contraste y
contorno. En Roku se recupera el acento azul y se conserva el contorno
de las acciones del detalle y del reproductor. Los colores semánticos de
error, reproducción en vivo y favoritos se mantienen. La paleta propia
no cambia la apariencia de los diálogos que dibuja Roku OS.

Prioridad de sinopsis
---------------------

En Jixen el cliente Portal toma la descripción recibida antes del campo
genérico de sinopsis. La normalización de episodios reconoce además
alias cortos y no depende de una traducción en el dispositivo. El selector
de Roku conserva esa prioridad para el mismo título o episodio y omite
valores vacíos o malformados. No determina el idioma por el nombre del
campo ni modifica el idioma de la solicitud. Si el proveedor sólo entrega
una sinopsis en otro idioma, se conserva tal cual. No se agrega un servicio
externo.

Lecturas Roku por especialidad
------------------------------

Copias autorizadas bajo ``Roku/References``: los SHA-256 identifican
los archivos examinados en sitio, no una revisión integral de su
contenido. Los nombres con ``master`` son rótulos, no versiones
inferidas. Este subconjunto no amplía la población del procedimiento
de restauración anterior.

* Plataforma e integración: ``dev-doc-v2.0.tar.gz``
  (``aefa38bf32fe14e05dc840d79e8945ba846eb3bf3a34fcc23cc44bd645cf4aa2``).
  En ``docs/REFERENCES``: ``scenegraph/control-nodes/componentlibrary.md``
  (manifiesto, estados y nombres calificados) y
  ``brightscript/components/rosgnode.md`` (creación y ciclo de escena).
  ``playlet-0.48.11.tar.gz``
  (``02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca``)
  ilustra el orden en ``playlet-app/src/components/BootstrapScene/BootstrapScene.bs``:
  observar, asignar URI y crear el componente calificado al quedar listo.
  El manifiesto de la app señala una ruta embebida y
  ``playlet-lib/package.json`` copia el ZIP de biblioteca. No adoptar sus
  alternativas remotas ni inferir compatibilidad en el Roku objetivo.
* Video y catálogo: ``SceneGraphDeveloperExtensions-master.tar.gz``
  (``0b127d103ea31c52867ba5f87c56f52944f0f999b64fe30f400f16289be99d7e``),
  bajo ``extensions/SGDEX``: ``Views/VideoView/VideoView.brs`` retira
  observadores y limpia el nodo; ``Views/CategoryListView/CategoryListView.brs``
  y ``ContentManager/ContentManagerUtils.brs`` separan paginación y
  propiedad de la respuesta. XPR conserva sus propias guardas de
  generación, categoría y reintento.
  ``videoplayer-channel-master.tar.gz``
  (``141d50529941704f208ffbe5bbdcdc6eaa75c88ac2d166f914572d39902a635a``),
  ``components/SpringBoard.brs``, distingue estado, subtítulos y
  restauración de foco; no prueba reproducción en XPR.
  ``Emby.Roku-master.zip``
  (``8c157c931adcd8f8a6c77d87554bdd4154bec0ace53189c590510fed5e2d0431``),
  ``source/PaginatedDataLoader.brs``, ilustra cancelar por pantalla y
  no mutar resultados ante error; no copiar sus umbrales.
* Audio: ``dolby-audio-sample-master.tar.gz``
  (``52c8328cabb63d56af6cfc9cd77493fddee696e226e4066aba05f9648248ef09``),
  ``components/HomeScene.brs`` (líneas 56–64) consulta capacidad E-AC-3.
  En ``dev-doc-v2.0``, ``docs/SPECIFICATIONS/media/index.md`` y
  ``ifdeviceinfo.md`` precisan límites de multicanal y salida.
  Capacidad anunciada no prueba pista efectiva ni audio audible.
* Red: en ``dev-doc-v2.0``, ``ifurltransfer.md`` y ``rourlevent.md``
  distinguen identidad, cancelación, estado y evento de terminación.
  ``network-benchmark-master.zip``
  (``f68ed651296e2d0dfd4c036a28ea580b8518e87b0a588de35174d27b6f79e769``),
  ``HttpTransaction.brs`` (líneas 61–89), separa envío y terminación,
  pero no aporta el contrato requerido de identidad o cancelación.
* Build y Quality: ``SDK-Development-Guide-master.tar.gz``
  (``8464e5db9a54f76304a61e4af0d5f57ab1ca397fb75e52a9a3aff024cb5a61b2``),
  ``README.md`` hacia ``project-setup.md``, orienta sobre estructura;
  ``unit-testing-framework-master.tar.gz``
  (``8f109902b66d3bdc36c3375b6fbab1a73233fa1a5bb7caf45b9e2a050a934b4f``),
  ``docs/unit-test-framework.md`` y ``samples/RSGTestsExample/README.md``,
  orienta sobre aislamiento y traza de pruebas. No sustituye el lock,
  no actualiza BrighterScript y no constituye prueba nativa.


Contraste funcional de Hydra webOS
---------------------------------

Se leyó de forma selectiva la copia autorizada en Library
``XUPER-HYDRA-PORT-WEBOS-3.1.182.tar.gz``, SHA-256
``fa327c77cc17bd1557413f0b219dbd99c61f1a105e87af793cdef63c7c9b8fc8``.
Los siguientes miembros bajo ``tests/`` aportan casos de contraste,
no evidencia de ejecución de XPR:

* ``vod-resume-position.test.js`` (39–99) y
  ``vod-seek-landing.test.js`` (40–85): distinguir pausa/posición
  guardada, seek solicitado frente al obtenido, y cancelar al cambiar
  de título. El comportamiento de compensación webOS no impone
  repetir seeks ni cambiar el búfer nativo Roku.
* ``smooth-seek.test.js`` (63–116): límites ante keyframes, duración
  contradictoria y lecturas fallidas. No trasladar su procesamiento
  MPEG-TS/HTTP a Roku ni introducir FFmpeg externo.
* ``episode-list-art.test.js`` (26–35),
  ``episode-list-focus.test.js`` (38–45) y
  ``playback-reopen-and-posters.test.js`` (43–85): preservar foco,
  portadas y continuidad al cerrar/reabrir. No prueba negociación
  con Portal ni navegación real de XPR.
* ``search-screen.test.js`` (28–51, 97–125): limitar caché de portadas,
  preservar filas al recibir respuestas tardías y distinguir espera
  de resultado vacío. No copiar la estrategia de paginación webOS.

Sólo lectura de los miembros citados; los tests de referencia no se
ejecutaron ni se copiaron al producto. XPR conserva sus contratos
SceneGraph y pruebas dirigidas propias.

Ejemplos SDK de video, foco y observación
----------------------------------------

Se inspeccionaron miembros de segundo nivel de
``samples2-master.tar.gz`` (SHA-256
``af80071c0a2138e4da9df72fb455cc0921453f502dad145e8a5b4e7f6bff1a8a``).
Se verificó nuevamente esta identidad después de recuperar la copia de
Library; el cotejo de CRC de los miembros contenidos en las 14
ubicaciones ZIP citadas en esta sección terminó sin errores. Son 13
archivos ZIP distintos por SHA-256, porque el ejemplo ComponentLibrary
está duplicado. La comprobación cubrió los ejemplos seleccionados, no
todo el archivo ni su comportamiento. En la reanudación del 30 de
diciembre de 2026 se cotejó la misma copia (29,250,973 bytes, rótulo
master) y se inspeccionaron 53 archivos BrightScript/XML en esos
14 ejemplos anidados. Los patrones de posición de LoadingIndicator
respecto al contenedor y observación de loadStatus sirven para
contrastar el centrado y la propiedad de estados de carga, no para
adjudicar su presentación física. Las rutas siguientes son
relativas a ``samples2-master/``; las líneas identifican los pasajes
del archivo dentro de cada ZIP:

* ``media/VideoExample.zip``, ``components/videoscene.xml`` (15–23):
  asignar el contenido al nodo Video, darle foco e iniciar reproducción
  nativa. No demuestra compatibilidad de todos los formatos ni
  observación del búfer a lo largo de un título.
* ``advertising/CustomBufferScreenSceneGraphSample.zip``,
  ``source/FullRAFIntegration.brs`` (3–12) muestra un porcentaje de
  carga del contexto publicitario RAF; no es un extremo temporal
  de datos VOD disponibles. ``source/main.brs`` (77–83) suscribe avisos
  de posición, estado y navegación; ``source/ServerSideAdInsertion.brs``
  (50–75) los procesa por separado. No trasladar integración
  publicitaria, fuentes de medios ni el porcentaje RAF a XPR.
* ``ux components/events and observers/KeyEventsExample.zip``,
  ``components/keyeventsscene.xml`` (21–38): el receptor de foco
  maneja únicamente una pulsación reconocida e informa si consumió
  la tecla. En XPR esto se limita al contexto del control vigente,
  sin alterar el significado de Atrás en otros paneles.
* ``ux components/events and observers/EventObserverExample.zip``,
  ``components/eventobserverscene.xml`` (21–42): suscribir el evento
  del Timer antes de iniciarlo y actualizar nodos al recibirlo.
  El ejemplo no cubre retiro, sustitución ni avisos tardíos; XPR
  mantiene sus guardas de identidad y época y retira el observador.

El SDK archivado, ``docs/REFERENCES/scenegraph/media-playback-nodes/video.md``
(347–351, 374–383), describe ``bufferingStatus.percentage`` durante
la operación de carga y los campos de posición del búfer de pausa
sólo para video en vivo. No permiten dibujar un extremo confirmado
de búfer para VOD. La burbuja de destino de búsqueda de XPR debe
permanecer separada de la posición observada, expirar si no llega
confirmación y retirarse al ocultar controles o cambiar de fuente.
Estas lecturas no acreditan tiempos, imagen ni audio físicos.

No se ejecutaron los ejemplos ni se copiaron código, recursos o
direcciones de medios.

Biblioteca de componentes y entrada de texto
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la misma copia de samples2 con huella verificada se compararon
los miembros ``utilities/ComponentLibraryTestChannel.zip`` y
``ux components/control/ComponentLibraryTestChannel.zip``: ambos
tienen 35,033 bytes y SHA-256
``62e7c02c9621e18a2843bc4886d19b6ac21bb3d65426d23f7e8babfca39d782c``;
son copias idénticas, no dos implementaciones independientes.

* El manifiesto (10–12) identifica la versión 1.1.00001 del canal
  consumidor, no una versión de la biblioteca. No incluye
  ``sg_component_libs_provided`` ni la biblioteca embebida.
* ``components/LoadingScene.xml`` (7–22, 27–30) declara
  ``ComponentLibrary`` con identificador y URI remota, espera
  ``loadStatus=ready`` y sustituye el aviso por MainScreen. No
  incorpora tratamiento explícito de fallo, plazo, ni retiro de
  observador. ``components/MainScreen.xml`` (7–25) instancia
  ``SampleComponentLib:LoadingIndicator`` con prefijo de biblioteca.
* En XPR, revisión ``ee372071``, el manifiesto propio de
  ``xupertv-lib/src/manifest`` declara ``XuperTVLib`` y
  ``xupertv-app/src/components/BootstrapScene/BootstrapScene.brs``
  (17–31, 42–94) instala observadores antes de fijar una URI local,
  valida la identidad de avisos, aplica plazos y espera la activación
  del ``XuperTVLib:LibraryRoot``. El ejemplo respalda la forma de
  resolución por namespace y señal de carga, pero no demuestra que
  el empaquetado Modelo B, recursos locales o activación nativa de
  XPR sean correctos en hardware. No se adopta la descarga remota.

Los miembros de ``ux components/widgets/`` también se leyeron:

* ``KeyboardExample.zip`` (SHA-256
  ``56cee01375f58fae0df671f97079653b5bb78a04a5b9e93d369a8dbd956905f7``)
  y ``MiniKeyboardExample.zip`` (SHA-256
  ``5182c3ba0e6a13d0bbe697d5b505b9a06d05e54f9d90b2e61d28d20fd1646d55``):
  versiones 1.0.00000 (manifiestos 5–7) con interfaz HD (línea 23).
  ``components/keyboardscene.xml`` y ``components/minikeyboardscene.xml``
  (5, 14–21, 28–30) declaran foco inicial en su control de texto
  nativo y lo centran con su rectángulo medido. No contienen un
  manejador de tecla, observación de texto, confirmación, cancelación
  o integración de resultados de búsqueda.
* XPR usa ``KeyboardDialog`` en
  ``xupertv-lib/src/components/HomeScreen/HomeScreen.brs``
  (4085–4152 en ``ee372071``), con observación de texto, botones y
  cierre, validación de identidad, retiro de observadores y devolución
  de foco a HomeScreen. Un diseño de búsqueda integrada puede
  evaluar ``MiniKeyboard`` en un ámbito explícito, pero debe probar
  foco de entrada/salida, confirmación, cancelación, navegación
  independiente de resultados y avisos obsoletos. El ejemplo HD no
  demuestra geometría FHD, caracteres de español, ni operación con
  mando real; no justifica sustituir el diálogo vigente por sí solo.

Inspección de manifiestos y código únicamente, sin ejecutar, acceder
a direcciones remotas, copiar código ni extraer activos. No cambia
la aceptación de Modelo B, Build, LAB ni del flujo de publicación.

Centrado de indicadores y tamaño de la región
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la misma copia verificada de samples2 se consultaron los manifiestos
y los siguientes miembros, sin ejecutar ni extraer activos:

* ``media/PanelSet_and_Video.zip``, versión 1.0.2:
  ``components/LoadingIndicator/LoadingIndicator.brs`` (28–44, 54–73,
  88–96) observa dimensiones del padre, calcula proporciones y centra
  el conjunto dentro de la región. No se trasladan animaciones.
* ``ux components/widgets/BusySpinnerExample.zip``, versión 1.0.0:
  ``components/busyspinnerscene.xml`` (15–25) observa la carga del
  Poster nativo y usa sus dimensiones para centrar el spinner.
* ``ux components/screen elements/layout_groups/LayoutGroupExample.zip``,
  versión 1.0.0: ``components/layoutgroup.xml`` (14, 23–29) distingue
  foco y cálculo de centro mediante rectángulos medidos.

Aplicación propia en d6745279: caja nativa explícita sólo para el
spinner de VideoPlayer, centrada respecto al viewport visible y no
al Video ampliado por zoom, con separación del aviso. Los demás
consumidores mantienen sus dimensiones predeterminadas. RED de
geometría 2/5, GREEN 5/5 más dos controles de tamaño y control
nativo simulado; no acredita dibujo, foco o rotación en Roku físico.
No se copiaron código, recursos ni direcciones de los ejemplos.

Catálogo, filas y lectura de texto
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La misma copia verificada contiene los siguientes ejemplos, examinados
de forma selectiva y sin ejecutarlos. Sus manifiestos declaran la
versión 1.0.00000; ésta es la versión del canal de ejemplo, no la
versión mínima del SDK ni una garantía de compatibilidad de XPR.

* ``ux components/lists and grids/PosterGridExample.zip``,
  ``components/postergridscene.xml`` (14, 22, 36) establece el foco,
  observa contenido del lector y declara la colección PosterGrid.
  Aplicación: estados de arte por solicitud y foco estable; el
  indicador del Poster no confirma datos del catálogo ni un acierto
  de caché.
* ``ux components/lists and grids/RowListExample.zip``,
  ``components/rowlistcontent.xml`` (9–22, 24–37),
  ``components/rowlistscene.xml`` (18, 27–30) y
  ``components/rowlistitem.xml`` (8–10) separan contenido anidado,
  colección y proyección del foco de fila/elemento. Aplicación:
  distinguir la fila de Continuar viendo, el elemento seleccionado
  y el origen a restaurar, sin activar reproducción al mover el foco.
* ``ux components/lists and grids/MarkupGridExample.zip``,
  ``components/markupgridscene.xml`` (14, 20, 34–37) y
  ``components/markupgriditem.xml`` (8–9) enlazan proyección de datos
  y apariencia del foco sin convertir la vista en autoridad del
  resultado. Aplicación: mantener título, posición y disponibilidad
  de cada tarjeta como proyección de datos del dueño vigente.
* ``ux components/text/ScrollableTextExample.zip``,
  ``components/scrollabletextscene.xml`` (38, 55) centra la entrada de
  lectura en un nodo con foco nativo. Aplicación: sinopsis larga
  legible con foco recuperable; no asumir zona segura, escala ni
  desplazamiento físico a partir del ejemplo.

Ninguno acredita navegación física, permisos, caché o aislamiento
de sesión de XPR. No se adoptaron los datos, recursos o direccionamientos
de los canales de ejemplo.

La proyección Continuar viendo exige una identidad de cuenta o contexto
autorizado comprobable. El incremento local conserva el par de IDs
película/episodio y temporada en historial y foco; no crea filas de
Inicio de otros contextos ni presenta duración o estado no observado.
