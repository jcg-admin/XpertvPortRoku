.. _xpr-architecture-current-flows-persistence-and-operations:

=============================================================
Flujos, persistencia y operación: antecedentes y corte actual
=============================================================

:Baseline de código: ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Referencia institucional del corte histórico: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Perspectiva: AS-IS histórico del código candidato, sin promoción.

Las viñetas siguientes describen el árbol histórico 561b6bd, no la
composición productiva actual ni una instrucción de construcción vigente.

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

Localizadores del árbol histórico de esa vista: ``xupertv-roku/components/MainScene.brs:1–34``
(arranque), ``:146–169`` (evento y preparación automática) y ``:198–236``
(aplicación de respuesta y persistencia). Fuente de la vista de ese corte:
``diagrams/current-session-access.puml``. No declara una renovación
verificada en Roku ni modifica los diagramas AS-IS congelados.

Arranque y sesión técnica del Modelo B
-------------------------------------

La inspección de fuentes productivas en el corte
5dfa2698ae1c477c587ac3e86b95430b7049eb1a identifica una ruta distinta
del arranque histórico. Main de xupertv-app/src/source/Main.brs crea
BootstrapScene. BootstrapScene crea ComponentLibrary, observa loadStatus
y carga pkg:/lib/xupertv-lib.zip. Tras la carga crea XuperTVLib:LibraryRoot
y solicita libraryStartRequested bajo control de propietario y plazo.
LibraryRoot.xml de xupertv-lib/src/components declara la activación
diferida e incluye MainScene.brs; MainScene coordina las pantallas y
publica el estado de activación de UI. Esto verifica el contrato de
fuentes, no una carga nativa ni acceso efectivo al proveedor.

ActivateMainUi evalúa la sesión técnica con v4a26; si no es válida,
RegisterAccount prepara snToken y active sin pedir una cuenta propia.
OnSessionStale evita renovaciones superpuestas; OnRenewActive exige
respuesta del Task vigente, identidad técnica y escritura confirmada
de la sesión antes de authDone. El dato userId corresponde al contrato
técnico observado, no a una cuenta administrada por XPR. La validez
local por sí sola no prueba aceptación remota ni audibilidad.

``source/WatchPersistence/WatchPersistenceContext.brs`` (junto a
``WatchProgressStore.brs``) separa la sesión temporal de la huella opaca
del contexto local determinado por el proveedor. CurrentWatchScope
exige sesión técnica válida y marcador verificable; conserva el vínculo
histórico sólo hasta una migración confirmada. Una restauración incierta
impide acceso a datos persistidos sin inventar usuario nuevo. No se
introducen selector de perfiles ni autenticación interactiva. Los
resultados de almacenamiento y recuperación siguen sujetos a su
cualificación física; la lógica no acredita persistencia ante pérdida
de energía.

Para la composición y verificación vigentes consultar
:doc:`/engineering/build` y :doc:`/engineering/ci-cd`. El publicador
publicar_ota.py citado arriba pertenece al árbol histórico y no constituye
ruta autorizada del Modelo B. Bridge continúa opcional. La comprobación
de fuentes no autoriza construcción, instalación, OTA ni promoción.

Las fuentes PlantUML AS-IS están en ``diagrams/as-is-vod-selection.puml``,
``diagrams/as-is-playback-sequence.puml``, ``diagrams/as-is-vod-state.puml``
y ``diagrams/as-is-build-install.puml``. Los diagramas candidatos
anteriores son evidencia de perspectivas y revisiones diferentes, no
vistas de este baseline. Véase :doc:`as-is-code-baseline` para límites,
fuentes y calificación. No se declara un recorrido ejecutado en Roku.
