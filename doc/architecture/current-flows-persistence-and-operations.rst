.. _xpr-architecture-current-flows-persistence-and-operations:

=========================================
Flujos, persistencia y operación vigentes
=========================================

:Baseline de código: ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Referencia institucional activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Perspectiva: AS-IS del código candidato; inspección estática, sin promoción.

* Inicio: Main crea roSGScreen y MainScene; el flujo de registro y
  renovación usa RegisterAccount, OnRenewSnToken y OnRenewActive.
  :doc:`/architecture/flows-detail` y :doc:`/architecture/portal-api/index`.
* Catálogo: HomeScreen consume tareas y administra su estado y caché.
  :doc:`/analysis/catalog`.
* VOD: TryStartVod evalúa variantes; LaunchVodStream decide ruta directa
  o TsAudioProxy. OnVideoState maneja errores, variantes, URL y seek.
  :doc:`/architecture/player-integration`.
* MPEG-TS: TsAudioProxy procesa PAT/PMT y entrega bytes; la ruta de
  selección inspeccionada requiere HTTP. No es un transcodificador.
  :doc:`/architecture/ts-proxy`.
* HLS: ManifestProxy acumula e interpreta manifests y segmentos;
  :doc:`/architecture/media`.
* Duración: VodDurTask recupera ventanas de rango y estima por PTS;
  :doc:`/architecture/duration`.
* Bridge: BridgeTask controla sesión HTTP; el proceso FFmpeg transforma
  contenido y Bridge sirve HLS. :doc:`/architecture/bridge-flow`.
* Installer: selección, validación y envío del ZIP al instalador de Roku;
  :doc:`/architecture/installer-flow`.
* Construcción: publicar_ota.py genera ZIP y compila auxiliares Windows;
  existe también construcción histórica separada en build/.
  :doc:`/engineering/build`.

Gestión de sesión: acceso automático
-------------------------------------

En el corte ``ccc3dac``, el Session Manager es una responsabilidad lógica
de MainScene, no un componente nuevo ni una pantalla de inicio de sesión.
Al arrancar, el canal reutiliza el contexto local válido. Si no está
disponible, prepara automáticamente el contexto interno del proveedor;
la pantalla de arranque informa el estado y no pide usuario, contraseña
ni credenciales. Si el Portal señala que el contexto requiere renovación,
MainScene la coordina y evita iniciar otra si ya existe una en curso.
Una respuesta vigente válida actualiza el contexto persistente y permite
continuar o retomar Home. El Portal sigue siendo una frontera externa;
«automático» no significa ausencia de validación del proveedor.

Localizadores de esa vista: ``xupertv-roku/components/MainScene.brs:1–34``
(arranque), ``:146–169`` (evento y preparación automática) y ``:198–236``
(aplicación de respuesta y persistencia). Fuente de la vista vigente:
``diagrams/current-session-access.puml``. No declara una renovación
verificada en Roku ni modifica los diagramas AS-IS congelados.

Las fuentes PlantUML AS-IS están en ``diagrams/as-is-vod-selection.puml``,
``diagrams/as-is-playback-sequence.puml``, ``diagrams/as-is-vod-state.puml``
y ``diagrams/as-is-build-install.puml``. Los diagramas candidatos
anteriores son evidencia de perspectivas y revisiones diferentes, no
vistas de este baseline. Véase :doc:`as-is-code-baseline` para límites,
fuentes y calificación. No se declara un recorrido ejecutado en Roku.
