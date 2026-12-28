Monolito modular Roku por componente
====================================

:Inventario actual: ``c9db16d0``.
:Alcance: estructura interna del canal; no acredita ejecución física.

XuperTV Roku sigue siendo un solo canal SceneGraph. Agrupa el XML,
BrightScript y colaboradores privados con el componente que los compone,
no por el tipo de archivo ni por el mecanismo de ejecución. Conserva
fuera del propietario los productores compartidos y las integraciones
con contrato independiente. La migración anterior retiró ``Tasks/``,
pero los grupos raíz ``playback/*`` todavía separan a los trabajadores
privados de su propietario real.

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
