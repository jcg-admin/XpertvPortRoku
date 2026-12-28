Monolito modular Roku por componente
====================================

:Inventario actual: ``70f48918``.
:Alcance: estructura interna del canal; no acredita ejecución física.

XuperTV Roku sigue siendo un solo canal SceneGraph. Agrupa el XML,
BrightScript y colaboradores privados con el componente que los compone,
no por el tipo de archivo ni por el mecanismo de ejecución. Conserva
fuera del propietario los productores compartidos y las integraciones
con contrato independiente. La primera migración ya ubicó los productores privados y sus
coordinadores bajo ``VideoPlayer/`` y separó el sondeo compartido.

Primer corte: VideoPlayer
-------------------------

Bajo ``xupertv-roku/components/VideoPlayer/`` van
``VideoPlayer.xml``, ``VideoPlayer.brs`` y los 14 colaboradores
BrightScript que sólo carga su XML. Sin subdivisiones por tipo:

* ``ApplicationSubtitles``, ``CaptionTrackSelection``,
  ``NativeAudioPreference`` y ``TsAudioPlayback``.
* ``LiveManifestTransport``, ``VodPlaybackWatchdog``,
  ``VodDurationProbe``, ``VodVariantRecovery`` y ``VodSourceProbe``.
* ``VideoViewportLayout``, ``PlaybackStatusProjection``,
  ``PlaybackTransportControls``, ``VodProgressPresentation`` y
  ``PlaybackMenuRows``.

En esa misma raíz, ``hls/``, ``audio/``, ``subtitles/``
y ``vod/`` agrupan sólo los pares XML/BrightScript de los productores
de reproducción indicados abajo. No arrastres por proximidad los scripts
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
     - ``bridge/``
     - ``VideoBridgeFactory`` crea el nodo para reproducción. La
       integración con Desktop es opcional; el canal no depende de
       ella para una fuente compatible.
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
     - ``CodecProbeTask/``
     - ``HomeScreen`` usa el mismo productor para cuadrícula y ficha;
       sus dueños son distintos. El Task indaga evidencia de formato,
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
es compartido: no se duplica para autenticación, catálogo y reproducción.

El catálogo usa ``CodecProbeTask`` desde cuadrícula y ficha: mantenlo
independiente de ``VideoPlayer``, en su propia carpeta cuando se retire
el grupo raíz ``playback/``. Portal y Bridge conservan por separado sus
fronteras ``portal/`` y ``bridge/``; ninguno queda subordinado al
reproductor.

El movimiento debe actualizar en el mismo incremento los URI activos
``pkg:/components/...`` de los XML y los localizadores activos de arneses, herramientas y admisión de fuentes
que consumen rutas, aun cuando ``CreateObject("roSGNode", "...")`` no
cambie. Se conservan nombres de componentes, tipo, campos,
``alwaysNotify`` y callbacks; comprueba cada consumidor individual y
la existencia de cada URI en el árbol candidato. No reescribas
manifiestos históricos, recibos ni localizadores que reproducen un
SHA anterior. Si un arnés admite ambos cortes, debe resolver la ruta
inequívoca de la revisión que se prueba.

Siguiente corte: HomeScreen
---------------------------

Su XML carga de forma exclusiva ``LivePlaybackRecovery``,
``LiveRemoteNavigation``, ``SearchCatalog``,
``CatalogPosterArtwork``, ``LiveStartupRecovery`` y
``LiveBrowserPresentation``. Son el primer alcance verificable para
``components/HomeScreen/``, junto con ``HomeScreen.xml`` y
``HomeScreen.brs``. Mantén fuera a ``VideoPlayer``, Portal,
Bridge y el sondeo de códec. No muevas vistas ni módulos de
``source/`` sólo por su nombre: inventaría sus consumidores primero.
Agrupa los seis colaboradores junto a su propietario sin introducir
carpetas genéricas ni anticipar más extracciones.

Fronteras de source y pruebas
----------------------------

El inventario de ``source/`` comprende 39 scripts en esta revisión.
La evidencia inicial son los URI declarados por los XML productivos:
24 scripts de carga única, 13 de carga múltiple y dos sin carga
explícita desde un XML. Importar un archivo no prueba que cada función
se use; antes de moverlo, verifica las llamadas, el alcance de
arranque y los consumidores externos a la composición.

* **Arranque y atribución.** ``Main.brs`` es el punto de entrada
  del canal: crea ``roSGScreen``, abre ``MainScene`` y espera
  al cierre. No pertenece a la carpeta de esa escena. En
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
  ``DeviceFeatureFlags`` y ``SceneOverlayNavigation``;
  ``SettingsScreen``, los tres scripts propios
  ``SettingsCodecPresentation``, ``SettingsConnectionPresentation``
  y ``SettingsOptionNavigation``. ``VideoPlayer`` carga
  ``NativeAudioTracks``, ``VideoBridgeFactory``,
  ``VodAudioPreference``, ``VodFallbackSelection`` y
  ``VodRouteContext``; ``ManifestProxy`` carga
  ``ManifestWindowLayout``, y ``TsAudioProxy`` carga
  ``TsAudioLanguagePolicy`` y ``TsProgramTables``.
  Los tres scripts de ``PortalRequestTask`` son
  ``PortalAttemptBudget``, ``PortalRequestCandidates`` y
  ``PortalResponsePolicy``: podrían quedar en su frontera Portal,
  no junto a la vista que solicita una operación.
* **Contratos compartidos.** ``PortalApi``, ``PortalIdentityHelpers``,
  ``PortalRouting`` y ``PortalSessionState`` se cargan desde
  ``MainScene``, ``HomeScreen``, ``VideoPlayer``,
  ``DebugScreen`` y ``CodecProbeTask``. La API entrega el
  transporte/resultado de operaciones a distintos dueños; el estado
  y la persistencia de sesión no son privados del consumidor que los
  consulta. ``ManifestProxyEndpoint`` enlaza a
  ``VideoPlayer`` con ``ManifestProxy``; si se mueve,
  ambos URI cambian juntos dentro de esa frontera. Otros contratos
  compartidos son ``ChannelUtilities``, ``HardwareCapabilities``,
  ``ProtocolAndParentalControls``, ``VisualTheme``,
  ``ClockDisplay``, ``DebugStatusPresentation``,
  ``AppTitleVersionLabel`` y ``HelpContent``. No los dupliques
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

Contraste comprobado con Playlet 0.48.11
----------------------------------------

Se verificó la copia autorizada ``playlet-0.48.11.tar.gz``, SHA-256
``02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca``,
leyendo miembros sin extraer ni incorporar fuentes o dependencias.
Playlet separa ``playlet-app``, ``playlet-lib`` y ``playlet-web``.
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
