Monolito modular Roku por componente
====================================

:Corte de conciliación de fuentes: ``bb6163d95589e973b64990cfd47fb166c1a6cde4``.
:Alcance: estructura interna del canal; no acredita ejecución física.

XuperTV Roku sigue siendo un solo canal SceneGraph. Agrupa el XML,
BrightScript y colaboradores privados con el componente que los compone,
no por el tipo de archivo ni por el mecanismo de ejecución. Conserva
fuera del propietario los productores compartidos y las integraciones
con contrato independiente. La primera migración ubicó productores
privados y sus coordinadores bajo ``VideoPlayer/``.

Composición plana verificada para regresiones
---------------------------------------------

En el corte de conciliación, la aplicación (``xupertv-app/src/``)
posee ``source/Main.brs``, el manifiesto del anfitrión, sus recursos
de arranque y el aviso de atribución. ``Main.brs`` crea
``BootstrapScene``. La biblioteca (``xupertv-lib/src/``) conserva
sus componentes y su manifiesto propio. No es otro canal instalable.

Para reproducir únicamente las regresiones del antiguo espacio plano,
usa un commit Git exacto, dos destinos nuevos fuera del checkout y
el perfil explícito; no se lee otro árbol ni hay fallback:

.. code-block:: sh

   revision="$(git rev-parse --verify HEAD)"
   work="$(mktemp -d)"
   python3 -B build/roku/prepare_sources.py --profile development-flat-replay \
       --revision "$revision" --proof "$work/source-receipt.json" "$work/source"

El recibo registra ``source_profile=development-flat-replay``,
el cambio de entrada de ``BootstrapScene`` a ``MainScene`` y
las huellas de ambas entradas en ``entry_projection``. La proyección
no cambia Git. Usa ``$work/source`` como raíz de las pruebas de
regresión que aceptan una ruta explícita. No representa el artefacto
embebido ni acredita su carga; no se incorpora a Modelo B. El perfil
plano ``owned-roku`` rechaza la entrada canónica BootstrapScene.
Las recetas fijadas a revisiones históricas conservan su alcance y sus
recibos. Bridge permanece un complemento independiente.

Construcción independiente y antecedentes de composición
--------------------------------------------------------

La arquitectura distingue dos proyectos construibles, aplicación y
biblioteca, y un solo runtime Roku. En el corte local ``3948e2d4`` se
observaron compilaciones manuales separadas de los proyectos fuente con
sus configuraciones BrighterScript. Esa observación no acredita una
receta reproducible ni la emisión de artefactos intermedios. Un
intermedio de compilación, si la receta lo requiere, no es un producto
publicable adicional.

Las comprobaciones actuales distinguen tres poblaciones:

* Compilación aislada del anfitrión y de la biblioteca por OID,
  configuración, entradas e identidad de herramientas. El modo de
  entrada del anfitrión es el canónico, sin sustitución.
* Ensamble de fuentes y guardas de inventario/huellas del recurso
  local. Un marcador sintético no equivale a un artefacto válido
  de biblioteca; la comprobación no concede admisión.
* Caracterización plana mediante el perfil explícito anterior. En
  revisiones previas se verificó también la creación directa de
  ``MainScene``; se conserva como evidencia histórica, no como
  ruta de arranque alternativa del canal actual.

Las compilaciones y regresiones no autorizan una instalación,
publicación o aceptación física.

Arquitectura objetivo P0: Modelo B, biblioteca embebida
-------------------------------------------------------

La composición plana queda limitada a la regresión explícita
``development-flat-replay``. No satisface Modelo B, no es ruta de
carga alternativa y no puede entrar al ZIP candidato.
El objetivo de Dirección mantiene dos construcciones independientes:
la biblioteca produce un artefacto SceneGraph con su propio manifiesto
e identidad, y la aplicación anfitriona incorpora esa salida exacta
una sola vez como recurso local ``pkg:/lib/xupertv-lib.zip``. Los recibos deben vincular revisión, herramientas,
versiones y SHA-256 tanto del artefacto de biblioteca como del recurso
embebido en la salida anfitriona. El canal a instalar es sólo el
anfitrión; no se instala ni se descarga otra aplicación o biblioteca.

El anfitrión conserva la escena raíz y observa el estado de
``ComponentLibrary`` antes de asignar el URI ``pkg:/...`` del recurso.
El estado ``ready`` no basta: primero hay que crear y validar el
componente de entrada con su espacio de nombres. En el árbol
conciliado, ``LibraryRoot`` es un ``Group`` montado bajo el anfitrión; la antigua ``MainScene`` queda para caracterización.
``BootstrapScene.brs`` distingue carga y activación: crea el hijo
``XuperTVLib:LibraryRoot``, publica el dueño exacto
(``librarySignalOwner``), observa ``libraryActivationStatus`` y
sólo entonces solicita ``libraryStartRequested``. Los avisos
deben proceder del nodo vigente; hay plazos independientes. El
estado ``ready`` del anfitrión requiere el acuse de activación.
La falla retira los nodos propios e informa un código BOOT fijo.
Que la fuente implemente este contrato no demuestra su ejecución
en firmware. Una biblioteca ausente, dañada o incompatible debe producir una salida
acotada, sin marcar la app lista ni intentar una descarga alterna.

La referencia autorizada Playlet 0.48.11 muestra el patrón en
``playlet-app/src/components/BootstrapScene/BootstrapScene.bs`` y
``playlet-lib/src/components/MainScene.xml``. Es una referencia de
implementación, no una garantía para XPR ni una razón para adoptar los
fallbacks remotos de Playlet. La instantánea autorizada de Library
``dev-doc-v2.0/docs/REFERENCES/scenegraph/control-nodes/componentlibrary.md``
describe el ciclo de carga, los componentes con espacio de nombres y
el manifiesto separado (incluido ``rsg_version=1.3``); su documentación
de URL no sustituye una prueba del URI embebido en el equipo objetivo.

Adjudicación y evidencia por nivel
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* **Fuentes y CI:** verifica las raíces, manifiestos y configuraciones
  de ``xupertv-app`` y ``xupertv-lib`` por separado, inventarios y
  regresiones sobre el mismo OID. Distingue los dobles del runtime:
  el plan o ZIP sintético sólo verifica los contratos que ejercita.
* **Artefactos bajo custodia:** previa admisión, verifica el inventario
  y SHA-256 real de la biblioteca. En el anfitrión, comprueba un único
  miembro en ``lib/xupertv-lib.zip``, igualdad exacta de bytes, ausencia
  de fuentes aplanadas de la biblioteca y correspondencia con ambos
  manifiestos. Identifica por separado ambos builds y sus recibos.
* **Roku físico:** una aprobación distinta permite instalar un ZIP
  nuevo, arrancar en frío sin conectividad externa, confirmar la
  carga local y la activación de ``LibraryRoot``, y probar rechazo
  acotado de biblioteca ausente, dañada o incompatible. No se
  intenta un fallback plano ni remoto.

``XPR-ROKU-LAB-0004`` y su expediente histórico son inmutables.
Los expedientes físicos de LAB-0010 y LAB-0011 tampoco se
modifican ni trasladan su evidencia a este OID. El retorno de
LAB-0010 se registra en :doc:`/quality/recovery-verification`.
Un ZIP anfitrión y su evidencia pertenecen a la revisión adjudicada.
La política vigente permite admisión privada automatizada por fase
cuando se satisfacen todos los controles y la procedencia exacta; no
requiere una aprobación humana rutinaria ni permite que la CI se
admita a sí misma. La admisión de fuentes, CI o evidencia histórica
no conceden permiso de instalación ni promoción estable.

Una demostración local sólo acredita el contrato que ejecute. La
verificación del canal instalado requiere, con autorización separada,
arranque en frío sin conectividad externa, carga del recurso embebido
y creación de la vista funcional inicial; también deben comprobarse
los estados de error y que no se necesita otra instalación. Este
documento no autoriza generar paquetes, instalar ni publicar.

Evidencia sintética y receta embebida
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En ``6fe90f53``, ``build/roku/embedded_source_assembly.py`` y el arnés
``build/roku-only/node/run_app_bootstrap.mjs`` ejercitan el traspaso
sintético al único destino ``pkg:/lib/xupertv-lib.zip`` y la entrada
automática sin volver al árbol plano. Por separado,
``build/roku/test_embedded_archive_guard.py`` verifica ZIP sintéticos:
inventarios, miembros seguros, integridad, versión y los bytes del
proveedor. Una identidad declarada no demuestra que el nombre calificado
del componente funcione en SceneGraph. Estos controles no producen el
instalable de XPR ni ejecutan el arranque en un Roku.

Para una admisión futura, registra el commit completo y las herramientas
fijadas por el lock para ambos proyectos. En biblioteca, fija
``xupertv-lib/bsconfig.json``, el manifiesto propio, los componentes,
scripts y recursos admitidos, el espacio de nombres y el componente de
entrada. Registra inventario y huella del artefacto resultante. En el
anfitrión, fija ``xupertv-app/bsconfig.json``, su manifiesto, punto de
entrada, escena de arranque y recursos propios. La receta deberá
verificar la huella de la biblioteca al incorporarla y al releerla del
anfitrión, sin sustituir el manifiesto de la app ni agregar otra ruta de
carga. El patrón se contrastó en Library con
``dev-doc-v2.0/docs/REFERENCES/scenegraph/control-nodes/componentlibrary.md``
(manifiesto y nombres calificados) y con
``Playlet 0.48.11/playlet-app/src/components/BootstrapScene/BootstrapScene.bs``
(observador antes del URI); el URI embebido está en el manifiesto de
esa app. Estas referencias no sustituyen la prueba en el equipo.

``build/roku/plan_package.sh`` admite hoy ``owned-roku`` por su
contrato vigente; el éxito del plan o de un guard sintético no admite
otro perfil. En el corte conciliado ya existen los lanzadores
``build/ci/embedded_library_build.sh`` y
``build/ci/embedded_host_build.sh`` para construcción interna y
externa por separado. Los consumidores verifican contratos y
evidencia exactos: el anfitrión requiere carril privado, receta de
escritura identificada, árbol limpio, admisión exterior y
procedencia interior. La existencia de estas herramientas no activa
sus fases ni sustituye ``verify_qualification_gate.py``. Un perfil
desconocido debe rechazarse, no tratarse como ``owned-roku`` ni entrar
por un empaquetador directo que no compruebe esa admisión. La admisión de construcción sigue su política privada vigente;
la instalación, prueba física y promoción estable son independientes.

Transición del punto de entrada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En ``b25988a9``, el ``Main.brs`` canónico de ``xupertv-app`` crea
``BootstrapScene``; la evidencia de fuentes de ``229c3738`` se
refiere a ese corte. El flujo anterior se conserva sólo como
caracterización mediante el perfil explícito ``development-flat-replay``:
proyecta una entrada de prueba hacia ``MainScene`` sin reescribir
``Main.brs`` en Git ni representar un instalable nuevo. La receta plana
histórica no se usa para construir el corte con entrada embebida.
Una prueba de fuentes o una regresión plana no acredita arranque
en hardware.

La receta embebida conserva la admisión en dos fases y no habilita
acciones por el resultado de un plan o de un doble. Primero se autoriza por
separado la construcción interna de la biblioteca para el commit y
perfil exactos, con inventario de insumos vinculado. Una vez producida
bajo esa autorización, se verifica su inventario efectivo y se calcula
el SHA-256 sobre los bytes reales. Sólo entonces la autorización de
construcción del anfitrión puede vincular esa huella, su único destino
embebido y el inventario exterior. La receta exterior debe comprobar
que esos bytes coincidan con los del artefacto interno autorizado.
Una huella esperada o simulada no sustituye esa comprobación. Este orden
no cambia la compuerta ni el estado de C06, BLD07 o Quality Gate, y no
autoriza instalación.

Primer corte: VideoPlayer
-------------------------

Bajo ``xupertv-lib/src/components/VideoPlayer/`` están
``VideoPlayer.xml``, ``VideoPlayer.brs`` y los 14 colaboradores
BrightScript que sólo carga su XML. Sin subdivisiones por tipo:

* ``ApplicationSubtitles``, ``CaptionTrackSelection``,
  ``NativeAudioPreference`` y ``TsAudioPlayback``.
* ``LiveManifestTransport``, ``VodPlaybackWatchdog``,
  ``VodDurationProbe``, ``VodVariantRecovery`` y ``VodSourceProbe``.
* ``VideoViewportLayout``, ``PlaybackStatusProjection``,
  ``PlaybackTransportControls``, ``VodProgressPresentation`` y
  ``PlaybackMenuRows``.

En esa misma raíz, ``hls/``, ``audio/``, ``subtitles/``, ``vod/``
y ``bridge/`` agrupan productores de reproducción. ``bridge/`` reúne
el par XML/BrightScript del Task y su fábrica exclusiva. No arrastres por proximidad los scripts
compartidos de ``source/``: sus consumidores no cambian por el traslado
del XML.

.. list-table::
   :header-rows: 1
   :widths: 20 21 31 28

   * - Componente
     - Destino en ``components/``
     - Consumidor y frontera
     - Campos del contrato
   * - ``PortalRequestTask``
     - ``portal/``
     - ``PortalApi`` crea el nodo; lo consumen la escena, catálogo y
       reproducción. El Task ejecuta HTTP y su política de respuesta,
       no decide navegación ni presenta errores.
     - Entrada: ``generation``, URLs, encabezados y cuerpo.
       Salida: ``rawResp``, ``error``; ambos notifican aun si se repite
       el valor.
   * - ``BridgeTask``
     - ``VideoPlayer/bridge/``
     - ``VideoBridgeFactory`` pertenece a ``VideoPlayer`` y crea el
       nodo para reproducción. La integración con Desktop es
       opcional; no se requiere para una fuente compatible.
     - Entrada: ``generation``, ``action``, ``bridgeHost``,
       ``payload``; salida: ``result``.
   * - ``ManifestProxy``
     - ``VideoPlayer/hls/``
     - ``LiveManifestTransport`` crea y retira el proxy. Conserva
       la ventana que puede servir y anuncia cuándo debe intervenir
       el reproductor nativo; no decodifica.
     - Entrada: generación y pares URL/encabezados. Salida: ``ready``,
       ``error``, ``coldNativeRequest``, ``warmPrimaryNeedsNative``
       y ``nativeRecoveryUrl``.
   * - ``TsAudioProxy``
     - ``VideoPlayer/audio/``
     - ``TsAudioPlayback`` controla el proxy local y aplica la pista
       elegida; el Task procesa MPEG-TS, no presenta menús.
     - Entrada: origen, encabezados, preferencia de pista y ``stopReq``.
       Salida: ``ready``, ``proxyUrl``, ``detectedTracksJson``,
       ``selectedAudioIdx`` y ``error``.
   * - ``SubtitleTask``
     - ``VideoPlayer/subtitles/``
     - ``ApplicationSubtitles`` solicita y observa la lectura. La
       vista conserva el control de la pista y su proyección.
     - Entrada: ``url``. Salida: ``cues``.
   * - ``VodDurTask``
     - ``VideoPlayer/vod/``
     - ``VodDurationProbe`` coordina el sondeo opcional de duración.
       El Task lee rangos; duración no equivale a avance.
     - Entrada: ``generation``, ``cancelled``, ``url`` y
       ``headers``. Salida: ``duration``.
   * - ``VodProbeTask``
     - ``VideoPlayer/vod/``
     - ``VodSourceProbe`` coordina el sondeo inicial y las alternativas
       de la selección vigente. MIME es evidencia declarada, no códec.
     - Entrada: generación, intento, pares de rutas y ``budgetMs``.
       Salida: ``selectedIndex``, ``sourceOutcome``,
       ``observedFormat`` y ``okUrl``; se observa ``okUrl``.
   * - ``CodecProbeTask``
     - ``HomeScreen/CodecProbeTask/``
     - ``HomeScreen`` es el único componente que crea el nodo,
       en dos sitios: cuadrícula y ficha, con propietarios de
       solicitud distintos dentro de la misma pantalla. El Task indaga evidencia de formato,
       no ocupa el rol de productor de catálogo o reproductor.
     - Entrada: generación, ``items`` y ``traceEvidence``.
       Salida: ``probeResult`` y ``done``.

Fronteras y migración verificable
---------------------------------

La composición actual parte de escena y coordinadores hacia el Task;
el Task recibe entradas y publica resultados que el consumidor valida
por propietario, generación o intento según su contrato. Mantén la
presentación y las decisiones de usuario fuera del worker. En
particular, ``CodecProbeTask`` importa políticas de Portal y capacidades
del dispositivo; moverlo no elimina esa dependencia. El cliente Portal
es compartido: no se duplica para inicialización técnica, catálogo y reproducción.

El sondeo de códec vive bajo ``HomeScreen/``, no bajo
``VideoPlayer/``. Portal conserva la frontera compartida ``portal/``.
El cliente Roku de Bridge pertenece a ``VideoPlayer/bridge/``;
``xupertv-desktop/bridge/`` permanece como producto separado. La
agrupación no cambia el nombre SceneGraph ``BridgeTask``, sus campos
ni su dependencia de ``ChannelUtilities``.

Los perfiles de desarrollo conservan ese cliente; los perfiles
propios excluyen el Task y mantienen la sustitución de su fábrica
por la variante sin Bridge. Contrasta los URI activos y el inventario
de ambos perfiles, compila fuentes y reproduce el replay. Las rutas
anteriores del Task y de la fábrica se reconocen sólo para proyecciones,
guardas y pruebas de revisiones históricas exactas; no se reescriben
manifiestos o recibos registrados. El traslado no acredita empaquetado,
ejecución de Desktop ni reproducción física.

Criterios del límite de reproducción
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En ``bb04c2da``, ``VideoPlayer`` decide qué fuente activar y conserva
el estado de reproducción. Es el único consumidor de ``VideoBridgeFactory``
y el único XML que inserta ``PlaybackStatusOverlay``. En esa revisión
el overlay aún está en la raíz de ``components/``; el traslado previsto
a ``VideoPlayer/`` no cambia su XML ni mueve la política de interfaz.

* **Puente opcional.** La fábrica lee la preferencia mediante
  ``PcBridge_LoadHost`` y crea ``BridgeTask`` sin decidir la fuente.
  ``VideoPlayer`` conserva generación, nodo solicitante y par host/SID:
  valida nodo y generación antes de consumir el resultado; un cierre
  se dirige al host de la sesión, no a la preferencia actual. El Task
  recibe entradas, usa un puerto local y devuelve ``result`` con
  generación y resultado de HTTP. No decide la ruta de reproducción
  ni toma foco o control de la interfaz.
* **Overlay.** El contrato sólo proyecta ``message`` y ``hint``,
  ambos alias de etiquetas. ``PlaybackStatusProjection`` y
  ``VideoViewportLayout`` son colaboradores del reproductor: éste
  conserva el modo, el menú y el estado ocupado. El overlay no posee
  temporizadores, llamadas de red ni la decisión de cancelar VOD.
* **Extracción pendiente de justificar.** La proyección y el layout
  repiten la regla de visibilidad por modo y menú; antes de extraer
  un predicado común, prueba ambas transiciones. El Task repite
  lanzamiento, espera y cancelación de HTTP con plazos y resultados
  distintos según acción; un servicio común sólo procede si las
  pruebas conservan los errores, plazos y retiro de cada solicitud.
  El protocolo de Desktop y los auxiliares compartidos permanecen
  fuera de la vista; no se crea un servicio por convenio de carpetas.

La aceptación del límite requiere que la verificación estática
``build/roku/verify_component_boundaries.py`` se ejecute en
``build/ci/roku_verify.sh`` sobre el OID exacto. Debe rechazar URI
productivos obsoletos, ausentes o con mayúsculas distintas; cargas
de scripts remotas o que crucen proyectos; declaraciones o cargas
duplicadas; y consumidores ajenos del Task o su fábrica. Las
excepciones de recursos no ejecutables deben ser explícitas
(por ejemplo, la imagen de arranque del anfitrión usada por Setup).
Los localizadores históricos no son una segunda ruta del runtime.

Complementa el resultado estático con compilación app/lib, inventarios
de desarrollo y perfil propio y replay en el corte exacto. Incluye
casos de resultado tardío, retiro del dueño y visibilidad al abrir o
cerrar el menú. Esto verifica fuentes y contratos locales, no la
resolución nativa de ``pkg:/``, una ejecución de Desktop o Roku, ni
la aceptación global de la arquitectura.

Auditoría de dependencias SceneGraph
------------------------------------

La revisión manual de la referencia publicada ``46e136d8`` registró
30 scripts XML en ``VideoPlayer`` (15 de ``source/`` y 15 de
``components/``), 26 en ``HomeScreen`` (19 y siete) y diez en
``MainScene`` (ocho y dos). Estas cifras describen la referencia,
no son métricas de diseño. El corte local ``7f0ce7b0`` retiró
dos cargas verificadas como innecesarias:

* ``HomeScreen.xml`` no llama a ``Help_Get``. Su único
  consumidor productivo directo es ``PlaybackErrorDialog``;
  ``HelpContent.brs`` se trasladó junto a ese diálogo y se
  conserva su carga XML en el diálogo.
* ``MainScene.xml`` ya no carga ``DeviceFeatureFlags.brs``.
  Sus funciones no tienen llamadas productivas externas al propio
  archivo ni están enlazadas como callbacks de la escena. El archivo
  sigue en ``source/``; no se eliminó.

No es seguro retirar una carga de Portal por verla repetida en varios
XML: ``VideoPlayer`` llama a ``Api_OpTask`` y ``Api_ParseOp``
y consulta la sesión; ``PortalApi`` usa ``Api_BuildPortalUrls``
de ``PortalRouting``, el estado de sesión y los auxiliares de identidad
y protocolo. A su vez, ``PortalSessionState`` usa ``JsonEsc`` y
``CoerceInteger`` de la API. Es un conjunto de dependencias real.
Distínguelo de un callback SceneGraph: ``MainScene`` llama a
``ClearHistoryMemory`` y ``ClearFavoritesMemory`` mediante
``CallFunc`` sobre la interfaz declarada de ``HomeScreen``.
Mover proveedores exclusivos de VOD o separar un contrato puro
requiere su propia validación; reducir la cuenta no es el objetivo.

El movimiento debe actualizar en el mismo incremento los URI activos
``pkg:/components/...`` de los XML y los localizadores activos de arneses, herramientas y admisión de fuentes
que consumen rutas, aun cuando ``CreateObject("roSGNode", "...")`` no
cambie. Se conservan nombres de componentes, tipo, campos,
``alwaysNotify`` y callbacks; comprueba cada consumidor individual y
la existencia de cada URI en el árbol candidato. No reescribas
manifiestos históricos, recibos ni localizadores que reproducen un
SHA anterior. Si un arnés admite ambos cortes, debe resolver la ruta
inequívoca de la revisión que se prueba.

HomeScreen y sus colaboradores
------------------------------

Su XML carga de forma exclusiva ``LivePlaybackRecovery``,
``LiveRemoteNavigation``, ``SearchCatalog``,
``CatalogPosterArtwork``, ``LiveStartupRecovery`` y
``LiveBrowserPresentation``. Están agrupados en
``components/HomeScreen/``, junto con ``HomeScreen.xml`` y
``HomeScreen.brs``. Mantén fuera a ``VideoPlayer`` y Portal; no
mezcles el cliente de Bridge ni el sondeo de códec con estos
colaboradores. No muevas vistas ni módulos de
``source/`` sólo por su nombre: inventaría sus consumidores primero.
El sondeo y ``PlaybackErrorDialog`` se agrupan como componentes propios
dentro de la pantalla. ``CatalogStateView`` tiene módulo independiente:
``components/CatalogStateView/``. Su XML es el único importador de su
script; la pantalla crea el nodo y le entrega el modelo mediante
``PresentCatalogState``. La vista tiene el ciclo de vida de sus hijos
e indicador; HomeScreen conserva las decisiones de catálogo y la
propiedad del contenedor. La migración conservó los estados de la vista; el incremento
funcional posterior entrega las dimensiones del área lógica FHD
disponible a partir del rail y la posición de la cuadrícula ya
compuesta. Las vistas vacía, de error y de carga centran sus textos
y acciones en esas dimensiones; las siluetas de carga quedan
dentro del área segura. Para Live se centra el indicador sobre la
huella de video de la vista previa existente, sin banda opaca;
el contenedor retira explícitamente cualquier indicador antes de
reemplazar el área. La composición física, incluida la escala
aplicada por firmware, permanece sin cualificar. El colaborador
``components/HomeScreen/CatalogTileLayout.brs`` calcula el espacio
de las portadas del catálogo incluyendo los cuatro píxeles del
marco, rótulo y separación. Con el origen lógico usual, los 790
píxeles disponibles para dos filas requieren limitar la imagen a
326 píxeles de altura. La firma de renderizado incorpora las
dimensiones calculadas para recrear las tarjetas cuando cambia el
área, sin cambiar el número de columnas, el desplazamiento o la
selección. Live conserva su presentación específica. El verificador de fronteras comprueba ubicación,
declaración y consumidor exclusivos; los arneses de reproducción
histórica conservan la selección explícita de la ruta antigua si
el corte reproducido aún la utiliza.

Fronteras de source y pruebas
----------------------------

El inventario de ``source/`` comprendía 39 scripts en ``70f48918`` (antes del corte local).
La evidencia inicial son los URI declarados por los XML productivos:
24 scripts de carga única, 13 de carga múltiple y dos sin carga
explícita desde un XML. Importar un archivo no prueba que cada función
se use; antes de moverlo, verifica las llamadas, el alcance de
arranque y los consumidores externos a la composición.

* **Arranque y atribución.** ``Main.brs`` es el punto de entrada
  del canal: crea ``roSGScreen``, abre ``BootstrapScene`` en el
  corte conciliado y espera al cierre. El inventario de 70f48918
  usaba ``MainScene``. No pertenece a la carpeta de esa escena. En
  ``BrandAttribution.brs`` no se encontraron URI XML ni llamadas
  productivas directas a sus dos funciones públicas. No reasignes
  ni elimines ese archivo por el resultado de la búsqueda: verifica
  antes la atribución y sus consumidores de admisión.
* **Candidatos propios de HomeScreen.** Sólo su XML carga ``CatalogSelection``, ``CatalogViewport``,
  ``CategoryRailLayout``, ``LiveGuideLayout``,
  ``VodBadgeLayout``, ``VodCatalogPageData``,
  ``VodMetadataPresentation`` y ``VodSeasonPresentation``.
  Las llamadas a ``ResolveCatalogSelection`` y
  ``CatalogViewportOffset`` también residen en ``HomeScreen.brs``.
  Son candidatos de un corte separado del traslado de los seis
  colaboradores de ``components/``.
* **Otros candidatos de carga única.** ``MainScene`` carga
  ``SceneOverlayNavigation``;
  ``SettingsScreen``, los tres scripts propios
  ``SettingsCodecPresentation``, ``SettingsConnectionPresentation``
  y ``SettingsOptionNavigation``. ``VideoPlayer`` carga
  ``NativeAudioTracks``, ``VodAudioPreference``, ``VodFallbackSelection`` y
  ``VodRouteContext``; ``ManifestProxy`` carga
  ``ManifestWindowLayout``, y ``TsAudioProxy`` carga
  ``TsAudioLanguagePolicy`` y ``TsProgramTables``.
  Los tres scripts de ``PortalRequestTask`` son
  ``PortalAttemptBudget``, ``PortalRequestCandidates`` y
  ``PortalResponsePolicy``: se ubican con el Task en
  ``components/PortalService/``. Sólo el XML de ese Task puede
  importar sus cuatro scripts de transporte privados; el control
  de fronteras verifica ubicación, declaración y consumidores.
* **Contratos compartidos.** ``PortalApi``, ``PortalIdentityHelpers``,
  ``PortalRouting`` y ``PortalSessionState`` se cargan desde
  ``MainScene``, ``HomeScreen``, ``VideoPlayer``,
  ``DebugScreen`` y ``CodecProbeTask``. La API entrega el
  transporte/resultado de operaciones a distintos dueños; el estado
  y la persistencia de sesión no son privados del consumidor que los
  consulta. Estos cuatro colaboradores pertenecen a PortalService,
  conservando las importaciones de cada consumidor. En particular,
  el estado y la identidad se ubican en ``source/PortalService/``
  para continuar visibles al contrato global de persistencia de
  reproducción. Moverlos al ámbito exclusivo de componentes
  produjo siete referencias BS1140 no resueltas en
  ``WatchPersistenceContext``; la agrupación bajo el dominio fuente
  preserva la dirección de esa dependencia. El servicio compartido
  ``source/WatchPersistence/`` agrupa ``WatchPersistenceContext.brs``
  (contexto, migración y exclusión de acceso) y
  ``WatchProgressStore.brs`` (lectura y escritura de progreso).
  El primero conserva el ámbito de fuentes necesario para compartir
  los contratos técnicos de sesión con MainScene, LibraryRoot,
  HomeScreen, SettingsScreen y VideoPlayer; el segundo es consumido
  por HomeScreen y VideoPlayer. No se mueve a un componente privado
  ni se duplican implementaciones. La migración sólo cambia rutas y
  no altera contratos, datos persistidos ni nombres públicos.
  El auxiliar
  puro ``PortalValueFormatting`` se mantiene en ``source/``:
  la coerción también participa en selección de códec.
  ``PortalRetrySchedule`` permanece con la coordinación de escena
  porque su temporizador depende del dueño de la escena.
  Ninguna función, campo o nombre del Task cambió en la migración;
  los localizadores de caracterización admiten una sola ruta
  presente según el corte, sin recrear un árbol histórico.
  ``ManifestProxyEndpoint`` enlaza a
  ``VideoPlayer`` con ``ManifestProxy``; si se mueve,
  ambos URI cambian juntos dentro de esa frontera. Otros contratos
  compartidos son ``ChannelUtilities``, ``HardwareCapabilities``,
  ``ProtocolAndParentalControls``, ``VisualTheme``,
  ``ClockDisplay``, ``DebugStatusPresentation``,
  y ``AppTitleVersionLabel``. No los dupliques
  ni construyas una carpeta comodín sólo para sacarlos de ``source/``.

En Playlet la decisión también depende del propietario y del alcance:
``playlet-app/src/source/Main.bs`` conserva el arranque,
``AppManager.spec.bs`` vive junto a ``AppManager.bs``, y
``playlet-lib/src/components/VideoPlayerDev/tests/`` reúne
``VideoPlayerDevSeam.spec.bs`` y su doble XML/BrightScript. No hay
una regla universal de que todas las pruebas deban vivir junto al
producto. XuperTV mantiene ``tests/roku/`` fuera del paquete y separa
allí las pruebas que usan componentes productivos, el loopback y la
ejecución nativa. Si conviene agrupar una suite de dueño único, hazlo
dentro de ese árbol no productivo y actualiza sus ejecutores y rutas
en el mismo corte. Una prueba que cruza catálogo y reproducción se
identifica por el flujo comprobado, no por la carpeta de cada archivo
ejecutado. No copies la convención de Playlet si altera admisión,
descubrimiento o empaquetado de las pruebas de XuperTV.

Resultado del corte HomeScreen y VOD
-------------------------------------

Se confirmó que VodFallbackSelection sólo se llama desde
VodVariantRecovery y que VodRouteContext sólo lo usa
VodSourceProbe; ambos viven en VideoPlayer/vod/. La preferencia
de audio tiene dos consumidores dentro del mismo propietario,
VideoPlayer y NativeAudioPreference, por lo que VodAudioPreference
reside en VideoPlayer/audio/. Los arneses llaman a esas mismas
fuentes, no a copias.

La decisión de conservar un formato observado recibe la evidencia,
la identidad de ruta (generación, intento, variante, índice y URL) y
el formato alternativo. Esta función no lee ni cambia el estado
del componente. El controlador retiene la propiedad del temporizador
y de la entrega al reproductor; una extensión de formato explícita
conserva precedencia. La comparación del callback antes y después
caracteriza la frontera sin cambiar su contrato.

Permanecen compartidos los contratos de Portal. El análisis del
ciclo de símbolos entre sesión y API, distinto del ciclo de
renovación en ejecución, se conserva en la guía Portal API. Ni la
nueva estructura ni el retiro de dos cargas obsoletas constituyen
por sí solos evidencia de ejecución nativa.

Contraste comprobado con Playlet 0.48.11
----------------------------------------

Se verificó la copia autorizada ``playlet-0.48.11.tar.gz``, SHA-256
``02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca``,
leyendo miembros sin extraer ni incorporar fuentes o dependencias.
Playlet separa ``playlet-app``, ``playlet-lib`` y ``playlet-web``.
Sus dos configuraciones Roku usan ``src/`` como raíz y generan
``playlet-app.zip`` y ``playlet-lib.zip`` por separado. El
manifiesto de biblioteca declara ``sg_component_libs_provided``;
el de la aplicación admite orígenes remotos, de depuración e
incrustados para cargarla. XuperTV toma la separación física de
responsabilidades, no ese mecanismo de ejecución o entrega.
Dentro de ``playlet-lib/src/components/`` se observa:

* ``AppController/`` contiene los pares de ``AppController``,
  ``AppRoot`` y ``AppScreens``. El grupo reúne la composición
  y sus colaboradores, no todos los XML de la biblioteca.
* ``Screens/SearchScreen/`` contiene el par de ``SearchScreen``,
  ``SearchSuggestionsJob.bs`` y las subcarpetas
  ``SearchFilters/`` y ``SearchKeyboard/``. La propia pantalla
  cancela el callback anterior y encola ``Jobs.SearchSuggestionsJob``.
  ``Jobs`` en esta llamada es un espacio de nombres, no una carpeta
  raíz para reunir todos los trabajos.
* ``ButtonEx/`` aloja el par de un control reutilizable. Los trabajos
  con propietario concreto también se quedan junto a él:
  ``VideoPlayer/VideoContentJob.bs`` y
  ``VideoPlayer/MarkVideoWatchedJob.bs``.
  ``JobSystem/`` contiene infraestructura de ejecución de Playlet
  (por ejemplo ``JobQueueTask`` y ``JobTask``); no es equivalente
  a sus trabajos de producto ni se incorpora a XuperTV.

La adaptación es la propiedad del código y la cercanía de los
colaboradores, no copiar el árbol completo, sus complementos de
BrighterScript, su sistema de trabajos ni sus servicios.

Contexto técnico de persistencia sin cuentas propias
---------------------------------------------------

Dirección aclaró el 30 de diciembre de 2026 que la arquitectura
del canal no incorpora login, registro, cuentas propias, perfiles
ni autenticación adicional. La inicialización y renovación de
sesión del proveedor son fronteras técnicas; no constituyen un
servicio de identidad humana de XPR. La privacidad y autorización
de recursos y el PIN parental se mantienen.

La identidad de persistencia prevista para datos locales debe ser
estable por contexto técnico autorizado del proveedor/configuración,
incluido el caso sin identificador verificable de usuario. No
derivarla de credenciales, tokens, sesión volátil o URLs privadas.
Separar identidad persistente del dueño/época de peticiones
asíncronas: renovar sesión no debe borrar progreso ni permitir
un callback retirado; cambiar contexto debe retirar dueño y
evitar mezclar datos. No migrar registros ambiguos. Los arneses
previos de scope/account conservan su alcance histórico; no
demuestran el fallback de identidad hasta que Engineering y
Quality lo implementen y verifiquen en el corte exacto.

Evolución deliberada de contextos (Dirección, 00:14)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**AS-IS al corte integrado 5f79d730:** la infraestructura de
persistencia existente verifica un alcance derivado de datos del
proveedor. En ``WatchPersistenceContext.brs``, BuildVerifiedWatchScope
y CurrentWatchScope aún consultan el campo técnico userId de la
sesión. En PortalSessionState se usa en la validación y carga de
datos de sesión del proveedor. Esto caracteriza el contrato actual,
no establece un requisito de cuenta XPR ni de identidad humana;
tampoco demuestra que la persistencia local funcione sin ese campo.

**TO-BE vigente:** una aplicación autónoma con contexto local
predeterminado, estable por proveedor/configuración autorizados
aun sin userId verificable. Se conserva la autorización técnica
necesaria para consultar el servicio, sin login propio, perfiles
ni sincronización. El valor predeterminado no es un usuario
ficticio. Si una configuración es ambigua, no unir registros
históricos ni ampliar acceso. La política de retención y aislamiento
se comprueba mediante cambio de proveedor/configuración, renovación
de sesión y arranque frío, sin datos sensibles en registros.

Las siguientes fronteras son conceptuales y no obligan a crear
clases, nodos, interfaces ni un árbol nuevo:

.. list-table:: Responsabilidades y evolución
   :header-rows: 1
   :widths: 20 43 37

   * - Frontera
     - Responsabilidad vigente
     - Extensión eventual, no implementada
   * - Provider
     - Identidad/configuración técnica estable y disponibilidad;
       no almacena progreso ni decide un perfil.
     - Adaptadores adicionales sólo por necesidad aprobada.
   * - Session
     - Autorización técnica, renovación y época del dueño;
       no es identidad persistente.
     - Integración de autenticación propia sólo si Dirección
       aprueba producto y política de acceso independientes.
   * - Profile
     - Contexto local predeterminado implícito; sin selector,
       registro ni entidad de usuario.
     - Perfiles múltiples/infantil, ámbito de preferencias y
       gestión de identidad, sólo tras autorización.
   * - Persistence
     - Identidad local estable, esquema, límites, escritura/lectura,
       limpieza explícita y migración conservadora.
     - Sincronización remota, resolución de conflictos y
       migraciones multiperfil sólo bajo diseño y autorización
       nuevos; no se reserva una API de red anticipadamente.
   * - Playback
     - Progreso confirmado, intento, posición y observadores;
       consume contexto autorizado sin conocer login o secretos.
     - Podría recibir preferencias de otro contexto futuro
       mediante el contrato vigente, sin asumir cuenta humana.

SRP distingue identidad estable de sesión volátil, decisión de
perfil y dueño del intento. OCP y DIP se aplican en los puntos
de decisión existentes: evitar que los consumidores de progreso,
favoritos, historial y Video dependan directamente del campo
userId o de particularidades del proveedor cuando no sean parte
del contrato técnico. Mantener funciones y datos propios y
admitir dobles de prueba; no incorporar contenedores de inyección,
jerarquías de perfiles, servidores o capas genéricas por si acaso.
KISS y YAGNI: conservar el monolito modular y resolver sólo la
necesidad actual; evaluar extensión cuando exista un caso aprobado
y evidencia de necesidad.

El diseño no concede permisos nuevos, no introduce un servicio
externo obligatorio ni cambia el hito LAB-0013. Las futuras
preferencias por perfil, restricciones infantiles diferenciadas
del PIN actual, sincronización y autenticación propia son opciones
de evolución, no requisitos comprometidos. No modificar el alcance
vigente para prepararlas ni declarar que existen.

Implementación local de contexto predeterminado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte local 089ab233: ab019c4d y 16c5f81d implementan la frontera
persistente descrita arriba. ProviderLocalWatchPair se deriva de
un identificador técnico validado del proveedor seleccionado;
BuildVerifiedWatchScope verifica la identidad declarada de la
activación y genera una huella opaca. CurrentWatchScope la contrasta
con el contexto técnico autorizado, sin que la clave nueva
dependa de userId, token o sesión volátil. El contrato de sesión
del proveedor aún valida su identificador técnico userId en
PortalSessionState, sin convertirlo en perfil humano. No exigir
login ni añadir servicio de identidad al producto.

LegacyVerifiedWatchScope sólo reconoce la vinculación anterior
exacta; MigrateLegacyWatchContext valida previamente colecciones
acotadas, rechaza mezcla/destino ambiguos, intenta escribir y
recupera representaciones originales ante fallo. Si queda pendiente,
conserva el alcance reconocible y RetryCachedWatchMigration
intenta una vez al arranque, sin solicitud adicional ni login.
No declarar atomicidad del registro de Roku por simulación.
26/26 contexto, 7/7 retención y 14/14 PIN compartido en sus
poblaciones; revisión independiente del corte 58/58, BSC app9/lib135
PASS. La migración y arranque observados son locales sintéticos;
queda verificar persistencia y cambio de configuración en Roku.

La proyección local Home del candidato b141818e consume la unión
de historial admitido y progreso incompleto por identidad exacta;
el consumidor sólo recibe el alcance opaco, no el identificador
técnico crudo. No se amplía la capa a perfiles, identidad de
usuario, sincronización remota ni autenticación propia. La
integración de ese candidato y la verificación física se
adjudican por separado.

En la integración local posterior 92f32def, la proyección de
Continuar viendo de b141818e y 5aa64610 se ubica junto a su
consumidor en ``components/HomeScreen/HomeContinueWatching.brs``;
HomeScreen.xml importa el colaborador y HomeScreen conserva la
lectura/validación de contexto, foco y despacho de navegación.
El colaborador proyecta historia admitida y progreso incompleto,
no inicia reproducción ni escribe registro; CatalogSelection
compartido conserva sus bytes mediante 34927d67. SearchCatalog
continúa como colaborador del mismo propietario; su recuperación
se verifica por separado. Esta propiedad concreta ejemplifica SRP
sin crear una capa de perfiles. El corte local contiene los cambios,
pero no acredita todavía una campaña combinada ni CI hospedada.

El candidato local 608c0af3 incorpora preferencias de audio de
Ajustes al consumidor nativo mediante 99e64201/00ebf11c y
80e1602c. El contrato separa idioma preferido, solicitud y pista
efectiva, mantiene la selección manual y limita la heurística
TS a modo automático. 7077c3cd preserva el dueño pausado y
aplaza la sustitución de fuente hasta una acción explícita de
Play; eaca2e27 conserva la indeterminación HEVC cuando los
datos de capacidad no concuerdan. Estas fronteras no introducen
dependencias de Bridge ni perfiles. Preferencia del usuario
local no equivale a cuenta ni a sincronización remota.
