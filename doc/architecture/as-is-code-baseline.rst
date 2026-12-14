.. _xpr-as-is-code-baseline:

AS-IS: baseline del código
===========================

:Baseline de código: ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Referencia institucional activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Perspectiva: AS-IS del código candidato; inspección estática, sin promoción.

Alcance
-------

El árbol contiene 79 archivos bajo la raíz del canal y sus
auxiliares, 15 componentes XML, 61
importaciones de scripts y 575 declaraciones léxicas
BrightScript. Las cifras no miden cobertura dinámica. El inventario
completo es ``.agents/workspace/agent-engineering/runs/coord-architecture-as-is/source-inventory.json``.

Subsistemas y fronteras
-----------------------

* Canal: BrightScript y SceneGraph XML; no se observan fuentes .bs en
  esta raíz. El manifest declara la identidad de la aplicación existente.
* Desktop: dos fuentes C# y paquetes históricos; Bridge usa FFmpeg y
  Installer invoca la interfaz de instalación de Roku. No son artefactos
  de prueba incorporados al canal.
* Configuración y sesión: Portal, registro, renovación y OTA de kit;
  OTA de configuración se distingue de actualización del ZIP.
* Reproducción: selección VOD, decodificación Video, HLS, TS, pistas,
  estimación de duración y recuperación. La ruta Bridge sigue presente.
* Ingeniería: build/ y .agents/ son infraestructura, no runtime Roku.


Componentes SceneGraph declarados
---------------------------------

La relación siguiente procede de las declaraciones XML. No constituye
evidencia de uso de todas las interfaces durante ejecución.

.. list-table::
   :header-rows: 1

   * - Componente
     - Extiende
     - Responsabilidad
     - Imports / campos
   * - ``DebugScreen``
     - ``Group``
     - Diagnóstico
     - 8 / 1
   * - ``HomeScreen``
     - ``Group``
     - Catálogo y navegación
     - 9 / 5
   * - ``MainScene``
     - ``Scene``
     - Escena y renovación de sesión
     - 7 / 4
   * - ``SettingsScreen``
     - ``Group``
     - Preferencias
     - 5 / 1
   * - ``SetupScreen``
     - ``Group``
     - Estado de configuración
     - 0 / 2
   * - ``BridgeTask``
     - ``Task``
     - Control HTTP de Bridge
     - 2 / 5
   * - ``CodecProbeTask``
     - ``Task``
     - Sonda de códecs / orígenes
     - 7 / 4
   * - ``ManifestProxy``
     - ``Task``
     - Adaptación HLS
     - 2 / 7
   * - ``OtaKitTask``
     - ``Task``
     - Consulta de configuración y versión
     - 6 / 7
   * - ``ProbeTask``
     - ``Task``
     - Sonda de URL
     - 1 / 6
   * - ``SrtTask``
     - ``Task``
     - Recuperación de subtítulos SRT
     - 1 / 2
   * - ``TsAudioProxy``
     - ``Task``
     - Señalización y transporte TS
     - 2 / 11
   * - ``VodDurTask``
     - ``Task``
     - Estimación de duración
     - 2 / 5
   * - ``XuperTask``
     - ``Task``
     - Solicitud Portal
     - 1 / 7
   * - ``VideoPlayer``
     - ``Group``
     - Control de reproducción
     - 8 / 29

Hallazgos de código, no propuestas
----------------------------------

* VodVariantScore considera Bridge disponible si el host no está vacío;
  PcBridge_LoadHost puede devolver un host predeterminado. RunBridgeTask
  contiene ping, pero no se acredita su uso como precondición del score.
* LaunchTranscode usa H.264, perfil High, nivel 4.1, altura máxima 1080,
  AAC estéreo de 192 kbps y HLS EVENT de 2 segundos objetivo. No se
  presupone un resultado real ni se declara streamcopy en esa rutina.
* LaunchVodStream condiciona TsAudioProxy a TS HTTP y criterios de pistas.
  PatchPmtPacket modifica señalización; no convierte códecs.
* Hardware_Detect consulta video; la inspección no acredita detección
  equivalente de audio en esa rutina. El estado de Video y el VOD interno
  no equivalen. OnBridgeSessionResult compara nodo y generación.
* build_all genera los dos ZIP históricos antes de compilar los EXE;
  no es evidencia de que el ZIP objetivo XpertvPortRoku.zip exista.

Trazabilidad de modelos
-----------------------

.. list-table::
   :header-rows: 1

   * - Modelo AS-IS
     - Fuente PlantUML
   * - Componentes actuales
     - ``diagrams/as-is-components.puml``
   * - Despliegue lógico actual
     - ``diagrams/as-is-deployment.puml``
   * - Organización física del código actual
     - ``diagrams/as-is-packages.puml``
   * - Selección y recuperación VOD actuales
     - ``diagrams/as-is-vod-selection.puml``
   * - Rutas de reproducción actuales
     - ``diagrams/as-is-playback-sequence.puml``
   * - Estados VOD asignados en el código
     - ``diagrams/as-is-vod-state.puml``
   * - Construcción e instalación existentes
     - ``diagrams/as-is-build-install.puml``

El registro ``.agents/workspace/agent-engineering/runs/coord-architecture-as-is/diagram-trace.json`` vincula cada modelo a sus
símbolos, líneas y SHA-256. Los modelos de actividad y estado son
proyecciones parciales de ramas estáticas, no autómatas exhaustivos.
Se requiere render y revisión visual; no se reutilizan SVG anteriores
como si fueran renders nuevos.

Localizadores de código
-----------------------

Las rutas son relativas a ``XuperTV Roku vmanguangua fixed/``; los números de línea
se congelan en el baseline declarado.

.. list-table::
   :header-rows: 1

   * - Símbolo
     - Archivo y línea
   * - ``Main``
     - ``source/main.brs:1``
   * - ``Hardware_Detect``
     - ``source/19d6e.brs:51``
   * - ``Hardware_CodecSupported``
     - ``source/19d6e.brs:43``
   * - ``PcBridge_LoadHost``
     - ``source/19d6e.brs:213``
   * - ``PcBridge_DefaultHost``
     - ``source/19d6e.brs:210``
   * - ``Api_OpTask``
     - ``source/a7f19.brs:135``
   * - ``Api_ParseOp``
     - ``source/a7f19.brs:149``
   * - ``RegisterAccount``
     - ``components/29bd4.brs:154``
   * - ``OnRenewSnToken``
     - ``components/29bd4.brs:169``
   * - ``OnRenewActive``
     - ``components/29bd4.brs:193``
   * - ``CheckOtaKit``
     - ``components/29bd4.brs:255``
   * - ``OnOtaDone``
     - ``components/29bd4.brs:267``
   * - ``TryStartVod``
     - ``components/5ac93.brs:688``
   * - ``VodVariantScore``
     - ``components/5ac93.brs:639``
   * - ``RetireVodSelection``
     - ``components/5ac93.brs:772``
   * - ``TryStartVodViaBridge``
     - ``components/5ac93.brs:790``
   * - ``OnBridgeSessionResult``
     - ``components/5ac93.brs:827``
   * - ``StopPcBridge``
     - ``components/5ac93.brs:851``
   * - ``PlayVodUrl``
     - ``components/5ac93.brs:878``
   * - ``LaunchVodStream``
     - ``components/5ac93.brs:935``
   * - ``OnVideoState``
     - ``components/5ac93.brs:1851``
   * - ``TryNextVodVariant``
     - ``components/5ac93.brs:1079``
   * - ``StartTsAudioProxy``
     - ``components/5ac93.brs:1006``
   * - ``StartVodDurTask``
     - ``components/5ac93.brs:973``
   * - ``SetVodPlaybackState``
     - ``components/5ac93.brs:2059``
   * - ``RunBridgeTask``
     - ``components/Tasks/BridgeTask.brs:5``
   * - ``RunTsProxy``
     - ``components/Tasks/TsAudioProxy.brs:5``
   * - ``ServeClient``
     - ``components/Tasks/TsAudioProxy.brs:124``
   * - ``PatchPmtPacket``
     - ``components/Tasks/TsAudioProxy.brs:639``
   * - ``ParseHttpUrl``
     - ``components/Tasks/TsAudioProxy.brs:864``
   * - ``RunProxy``
     - ``components/Tasks/68d2f.brs:4``
   * - ``AccumulateAndBuild``
     - ``components/Tasks/68d2f.brs:90``
   * - ``IngestManifest``
     - ``components/Tasks/68d2f.brs:142``
   * - ``RunVodDur``
     - ``components/Tasks/VodDurTask.brs:5``
   * - ``FetchVodRange``
     - ``components/Tasks/VodDurTask.brs:31``
   * - ``VodPtsSeconds``
     - ``components/Tasks/VodDurTask.brs:114``
   * - ``RunOtaCheck``
     - ``components/Tasks/OtaKitTask.brs:5``
   * - ``XuperTask``
     - ``components/Tasks/9c751.brs:4``
   * - ``LaunchTranscode``
     - ``installer/XuperTvBridge.cs:593``
   * - ``HandleHlsFile``
     - ``installer/XuperTvBridge.cs:705``
   * - ``DiscoverRokus``
     - ``installer/XuperTvInstaller.cs:969``
   * - ``PostPluginInstall``
     - ``installer/XuperTvInstaller.cs:1388``
   * - ``CheckGitHubUpdate``
     - ``installer/XuperTvInstaller.cs:868``
   * - ``build_all``
     - ``installer/publicar_ota.py:48``

Brechas y condiciones de cierre
-------------------------------

No se acredita ejecución en Roku físico, reproducción audiovisual,
Windows nativo, build actual completo, publicación ni equivalencia
integral. Falta revisar exhaustivamente relaciones dinámicas, rutas
de error, estados y persistencia de todos los componentes, además de
reproducir los controles de inventario y transportes previamente
reportados con discrepancias. La cobertura de archivos no implica
cobertura de comportamiento. No se cambia el producto, Ownership ni
Assignments.
