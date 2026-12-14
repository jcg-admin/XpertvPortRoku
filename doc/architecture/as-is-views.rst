.. _xpr-as-is-architecture-views:

Vistas arquitectónicas AS-IS
============================

:Baseline: ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Calificación: estática parcial; no adjudicación de equivalencia nativa.

Se complementa :doc:`as-is-code-baseline` con nueve vistas. No se
cambia el producto ni se diseña el TO-BE en estas vistas. El inventario
léxico y de interfaces se conserva en ``.agents/workspace/agent-engineering/runs/coord-as-is-readiness/code-relations.json``.
Los localizadores se refieren al baseline, no a fuentes trasladadas.

Vista lógica
------------

Main inicia MainScene; HomeScreen administra catálogo y navegación; VideoPlayer coordina las rutas directa, proxy y Bridge. SettingsScreen conserva preferencias y prueba Bridge. XuperTask y OtaKitTask separan solicitud y actualización de kit. Los campos XML son interfaces declaradas, no contratos temporales demostrados.

Apoyo documental: :doc:`/architecture/current-architecture`.

Localizadores:
* ``source/main.brs:1`` — ``Main``.
* ``components/17c82.brs:242`` — ``LoadCategoriesForSection``.
* ``components/41e70.brs:171`` — ``TestBridgeConnection``.
* ``components/5ac93.brs:688`` — ``TryStartVod``.
* ``components/Tasks/9c751.brs:4`` — ``XuperTask``.

Modelos: ``as-is-components.puml``.

Pendiente: Completar asociación de eventos, consumidores y responsabilidades de cada campo.

Vista de desarrollo
-------------------

El canal usa 25 fuentes .brs, 15 XML y recursos empaquetados; los nombres de archivo opacos no definen paquetes lógicos. Los imports pkg:/ exponen código compartido por componentes. El inventario léxico conserva declaraciones por ruta y línea, incluyendo init repetidos en distintos componentes. No se infiere un grafo de llamadas a partir de coincidencias de nombres.

Apoyo documental: :doc:`/architecture/structure-detail`.

Localizadores:
* ``source/a7f19.brs:135`` — ``Api_OpTask``.
* ``components/Tasks/68d2f.brs:4`` — ``RunProxy``.
* ``components/Tasks/8f036.brs:4`` — ``RunSrt``.

Modelos: ``as-is-packages.puml``.

Pendiente: Resolver dependencias dinámicas, consumidores indirectos y discrepancia de inventario existente.

Vista de procesos
-----------------

Main espera eventos de roSGScreen; las Tasks usan functionName, campos y callbacks. El control Bridge tiene operaciones asíncronas, respuesta con generación y cancelación; Bridge Windows acepta clientes, administra procesos y usa un propietario de sesión. La recepción de un evento no demuestra causalidad ni entrega nativa. Los puertos de mensajes y colas no son una única transacción.

Apoyo documental: :doc:`/architecture/session-race`.

Localizadores:
* ``components/5ac93.brs:827`` — ``OnBridgeSessionResult``.
* ``components/Tasks/BridgeTask.brs:5`` — ``RunBridgeTask``.
* ``components/Tasks/TsAudioProxy.brs:124`` — ``ServeClient``.
* ``installer/XuperTvBridge.cs:259`` — ``AcceptLoop``.
* ``installer/XuperTvBridge.cs:790`` — ``KillActiveStream``.

Modelos: ``as-is-process-boundaries.puml``, ``as-is-playback-sequence.puml``.

Pendiente: Distinguir productor, propietario, intento, observación, retiro y terminación de recursos; cualificación nativa pendiente.

Vista física
------------

El canal existe en Roku OS; Bridge e Installer son procesos auxiliares Windows. Bridge ejecuta FFmpeg y sirve HLS; el Installer habla con la interfaz de desarrollo del dispositivo. Portal, SLB, CDN y configuración remota son fronteras externas lógicas. La inspección no demuestra accesibilidad, permisos o disponibilidad de los servicios.

Apoyo documental: :doc:`/architecture/network`.

Localizadores:
* ``installer/XuperTvBridge.cs:593`` — ``LaunchTranscode``.
* ``installer/XuperTvBridge.cs:705`` — ``HandleHlsFile``.
* ``installer/XuperTvInstaller.cs:1388`` — ``PostPluginInstall``.
* ``components/Tasks/BridgeTask.brs:5`` — ``RunBridgeTask``.

Modelos: ``as-is-deployment.puml``.

Pendiente: Comprobar topología autorizada y capacidades de dispositivos; no conectar servicios reales en esta etapa.

Vista de datos
--------------

Existen kit empaquetado y copias OTA, registro de preferencias y cache de códecs. Api_SavePreferredPortalHost guarda preferencia; v4a21_saveOta escribe y relee antes de reportar resultado; v4a21_resetCache afecta la lectura. VideoPlayer usa inventarios y estado local. Installer mantiene configuración, selección de ZIP y autoridad de actualización. No se acredita atomicidad ni autenticidad por relectura.

Apoyo documental: :doc:`/architecture/portal-api/ota-session`.

Localizadores:
* ``source/72ab4.brs:64`` — ``v4a21_saveOta``.
* ``source/72ab4.brs:92`` — ``v4a21_resetCache``.
* ``source/a7f19.brs:55`` — ``Api_SavePreferredPortalHost``.
* ``source/19d6e.brs:174`` — ``CodecCache_Save``.
* ``installer/XuperTvInstaller.cs:395`` — ``SaveConfig``.

Modelos: ``as-is-data-flow.puml``.

Pendiente: Contrastar coherencia, recuperación de persistencia, identidad de entidad y cambio de sesión.

Vista de comportamiento
-----------------------

TryStartVod puntúa variantes; LaunchVodStream decide ruta; OnVideoState procesa estados del Video y TryNextVodVariant intenta alternativas. RetireVodSelection y OnBridgeSessionResult gestionan retiro y respuesta. SetVodPlaybackState es estado interno, no equivalente a todos los estados del decodificador. Se preservan oráculos anteriores y diferencias entre transporte y códec.

Apoyo documental: :doc:`/architecture/player-integration`.

Localizadores:
* ``components/5ac93.brs:688`` — ``TryStartVod``.
* ``components/5ac93.brs:935`` — ``LaunchVodStream``.
* ``components/5ac93.brs:1851`` — ``OnVideoState``.
* ``components/5ac93.brs:1079`` — ``TryNextVodVariant``.
* ``components/5ac93.brs:2059`` — ``SetVodPlaybackState``.

Modelos: ``as-is-vod-state.puml``, ``as-is-vod-selection.puml``.

Pendiente: Completar casos de error y continuidad Live/VOD; no afirmar alcanzabilidad física a partir de dobles.

Vista de seguridad
------------------

XuperTask configura certificados y usa URLs y cabeceras suministradas; admite HTTP 200 con prefijo de objeto antes de análisis semántico. BridgeTask admite host con esquema HTTP o HTTPS y la ruta TS revisada está limitada a HTTP. Installer tiene comprobaciones de identidad, autoridad y admisión de ZIP. No se acredita seguridad integral ni se publica información de credenciales. La prohibición Datadog es una restricción de Dirección, no un hallazgo de vulnerabilidad.

Apoyo documental: :doc:`/requirements/portal-trust`.

Localizadores:
* ``components/Tasks/9c751.brs:4`` — ``XuperTask``.
* ``components/Tasks/BridgeTask.brs:5`` — ``RunBridgeTask``.
* ``components/Tasks/TsAudioProxy.brs:864`` — ``ParseHttpUrl``.
* ``installer/XuperTvInstaller.cs:539`` — ``HasUpdateAuthority``.
* ``installer/XuperTvInstaller.cs:829`` — ``VerifyUpdateIdentity``.

Modelos: ``as-is-trust-boundaries.puml``.

Pendiente: Verificar propagación de cabeceras, autoridad, TLS, límites y errores sin tráfico real ni datos sensibles.

Vista de construcción
---------------------

publicar_ota.py contiene la construcción histórica de ZIP y EXE. build/ contiene aprovisionamiento bloqueado, perfiles optimized/diagnostic, herramientas Node/.NET y fachada declarativa. Los manifiestos históricos identifican revisiones y perfiles; no acreditan construcción actual de XpertvPortRoku.zip. La infraestructura de agentes no integra el runtime del canal.

Apoyo documental: :doc:`/engineering/build`.

Localizadores:
* ``installer/publicar_ota.py:48`` — ``build_all``.

Modelos: ``as-is-build-install.puml``.

Pendiente: Cualificar build histórico y aislamiento de artefactos; separar propósito de futuro ZIP instalable y herramientas de desarrollo.

Vista de trazabilidad
---------------------

Inventario original, relaciones léxicas, modelos y evidencias se vinculan por ruta, símbolo, línea, SHA-256 y revisión. Las unidades del contrato original R/D/Q y las 12 líneas del control anterior se conservan como referencias, no como asignaciones nuevas. El Knowledge Index deriva de RST versionado; las evidencias privadas no se exponen.

Apoyo documental: :doc:`/quality/recovery-verification`.

Localizadores:
* ``source/main.brs:1`` — ``Main``.
* ``components/5ac93.brs:772`` — ``RetireVodSelection``.

Modelos: registro de trazabilidad.

Pendiente: Revisar cobertura semántica, reconciliar recepciones posteriores y cualificar render; no sustituir evidencias por recuentos.

Límites y salida
----------------

La cobertura léxica no acredita cobertura funcional. No se renderizan
modelos sin PlantUML cualificado ni se declara ejecución nativa sin
evidencia. Los resultados permiten preparar trabajo de documentación
y cualificación; no autorizan una transición a Roku-only ni retiro
de Desktop. Véase :doc:`/project-management/planning/as-is-documentation`.


Nota de cualificación XPR-TSK-ASIS-Q02-02
-----------------------------------------

Mantener la distinción entre código candidato AS-IS, revisión histórica y objetivo futuro. La vista no prueba construcción ni instalación.

Referencia: ``XPR-TSK-ASIS-Q02-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

Se preservan 33 fuentes candidatas, diez AS-IS, y 13 fixtures históricos; no se mezclan sus versiones ni se afirma generación de SVG.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
