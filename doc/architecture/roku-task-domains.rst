Tareas Roku por dominio funcional
=================================

:Inventario AS-IS: ``63d0611f``.
:Alcance: organización interna del canal; no acredita ejecución física.

SceneGraph usa ``extends="Task"`` como mecanismo de ejecución, no como
responsabilidad funcional. En la revisión inventariada, los ocho pares
XML/BrightScript están bajo ``xupertv-roku/components/Tasks/``; ninguno
renderiza la interfaz. La ubicación propuesta se decide por quién
posee el resultado y qué contrato ofrece. Un XML de Task no convierte a
su propietario en una vista ni justifica un paquete genérico
``Tasks``, ``Workers`` o ``Utils``.

Inventario y ubicación por responsabilidad
------------------------------------------

Los destinos de la tabla son relativos a ``xupertv-roku/components/``.
Cada destino mantiene juntos el XML y el BrightScript del componente.

.. list-table::
   :header-rows: 1
   :widths: 20 21 31 28

   * - Componente
     - Dominio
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
     - ``playback/hls/``
     - ``LiveManifestTransport`` crea y retira el proxy. Conserva
       la ventana que puede servir y anuncia cuándo debe intervenir
       el reproductor nativo; no decodifica.
     - Entrada: generación y pares URL/encabezados. Salida: ``ready``,
       ``error``, ``coldNativeRequest``, ``warmPrimaryNeedsNative``
       y ``nativeRecoveryUrl``.
   * - ``TsAudioProxy``
     - ``playback/audio/``
     - ``TsAudioPlayback`` controla el proxy local y aplica la pista
       elegida; el Task procesa MPEG-TS, no presenta menús.
     - Entrada: origen, encabezados, preferencia de pista y ``stopReq``.
       Salida: ``ready``, ``proxyUrl``, ``detectedTracksJson``,
       ``selectedAudioIdx`` y ``error``.
   * - ``SubtitleTask``
     - ``playback/subtitles/``
     - ``ApplicationSubtitles`` solicita y observa la lectura. La
       vista conserva el control de la pista y su proyección.
     - Entrada: ``url``. Salida: ``cues``.
   * - ``VodDurTask``
     - ``playback/vod/``
     - ``VodDurationProbe`` coordina el sondeo opcional de duración.
       El Task lee rangos; duración no equivale a avance.
     - Entrada: ``generation``, ``cancelled``, ``url`` y
       ``headers``. Salida: ``duration``.
   * - ``VodProbeTask``
     - ``playback/vod/``
     - ``VodSourceProbe`` coordina el sondeo inicial y las alternativas
       de la selección vigente. MIME es evidencia declarada, no códec.
     - Entrada: generación, intento, pares de rutas y ``budgetMs``.
       Salida: ``selectedIndex``, ``sourceOutcome``,
       ``observedFormat`` y ``okUrl``; se observa ``okUrl``.
   * - ``CodecProbeTask``
     - ``playback/compatibility/``
     - ``HomeScreen`` usa el mismo productor para cuadrícula y ficha;
       sus dueños son distintos. El Task indaga evidencia de formato,
       no ocupa el rol de productor de catálogo o reproductor.
     - Entrada: generación, ``items`` y ``traceEvidence``.
       Salida: ``probeResult`` y ``done``.

Dependencias y migración verificable
-----------------------------------

La composición actual parte de escena y coordinadores hacia el Task;
el Task recibe entradas y publica resultados que el consumidor valida
por propietario, generación o intento según su contrato. Mantén la
presentación y las decisiones de usuario fuera del worker. En
particular, ``CodecProbeTask`` importa políticas de Portal y capacidades
del dispositivo; moverlo no elimina esa dependencia. El cliente Portal
es compartido: no se duplica para autenticación, catálogo y reproducción.

Un cambio de ubicación de estos pares debe actualizar en el mismo
incremento los URI ``pkg:/components/Tasks/NOMBRE.brs`` de sus XML y los
localizadores activos de arneses, herramientas y admisión de fuentes
que consumen rutas, aun cuando ``CreateObject("roSGNode", "...")`` no
cambie. Se conservan nombres de componentes, tipo, campos,
``alwaysNotify`` y callbacks; comprueba cada consumidor individual y
la existencia de cada URI en el árbol candidato. No reescribas
manifiestos históricos, recibos ni localizadores que reproducen un
SHA anterior. Si un arnés admite ambos cortes, debe resolver la ruta
inequívoca de la revisión que se prueba.

El movimiento no reorganiza por sí solo ``VideoPlayer``, ``HomeScreen``,
sus módulos vecinos, las vistas de catálogo ni la ubicación de funciones
compartidas de ``source/``. Su migración posterior depende de fronteras de
responsabilidad comprobadas y pruebas funcionales; no agregues capas
ni adoptes otra herramienta sólo para imitar un árbol de referencia.

Contraste comprobado con Playlet 0.48.11
--------------------------------------

Se leyó la copia autorizada ``playlet-0.48.11.tar.gz`` con SHA-256
``02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca``,
directamente por miembros, sin incorporar fuentes o dependencias.
El original separa ``playlet-app``, ``playlet-lib`` y ``playlet-web``;
la biblioteca agrupa componentes por responsabilidad, entre ellos
``VideoPlayer``, ``VideoFeed``, navegación, servicios y servidor Web.
Su configuración BrighterScript incluye ``source/**`` y
``components/**``; varios complementos aplican composición y bindings.
No se presupone que XuperTV use esos complementos.

En Playlet, ``VideoPlayer.xml`` extiende ``Video`` y
``VideoContentJob.bs`` usa servicios de contenido y utilidades de
cancelación. Los enrutadores HLS y DASH están en middleware Web y
usan el espacio de nombres ``Http``; ``DashManifest.bs`` usa
``CodecCapabilities``, una utilidad con su propio espacio de nombres.
``VideoPlayerDev`` es un componente distinto: su XML combina entradas
por campos, temporizadores y elementos visuales; su prueba de costura
importa el coordinador, el control de transporte y el adaptador del
nodo. El patrón aplicable es separar composición SceneGraph, políticas
y recursos, y probar quién puede publicar un resultado. No se copia
su organización completa, proveedor, middleware ni contrato.
