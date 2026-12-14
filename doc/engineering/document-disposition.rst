.. _xpr-document-disposition:

================================
Matriz de disposición documental
================================

:Estado: propuesta de Coordinación; no autoriza traslado.
:Población: 83 archivos de ``510cd22fbec4db40d01f155efb8811b284abccc0``.
:Fuente: ``document-disposition.csv``. Vista generada; no editar manualmente.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Ruta actual
     - Responsabilidad
     - Disposición
     - Destino propuesto
     - Riesgo
   * - ``doc/channel/assembly.rst``
     - Conciliar procedencia, distribución y fuente del puente
     - SPLIT
     - ``doc/engineering/source-reconciliation.rst``
     - Arquitectura del audio y prueba de correspondencia deben conservar localizadores.
   * - ``doc/channel/audio.rst``
     - Describir transcodificación y selección de variantes
     - SPLIT
     - ``doc/architecture/audio.rst``
     - Separar reglas de selección, ejecución y regresiones.
   * - ``doc/channel/baseline.rst``
     - Preservar el informe inicial E01–E15
     - ARCHIVE
     - ``doc/project-management/succession/baseline.rst``
     - No actualizar retroactivamente el informe de 8656d3b.
   * - ``doc/channel/bridge.puml``
     - Representación gráfica de Contrato de acuse y retiro de productor
     - MOVE
     - ``doc/architecture/diagrams/bridge.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/bridge.rst``
     - Contrato de acuse y retiro de productor
     - UPDATE
     - ``doc/architecture/bridge.rst``
     - Separar acuse de finalización real.
   * - ``doc/channel/bridge.svg``
     - Representación gráfica de Contrato de acuse y retiro de productor
     - MOVE
     - ``doc/architecture/diagrams/bridge.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/bridge_flow.puml``
     - Representación gráfica de Secuencia de formulario, escucha, sesión y proceso
     - UPDATE
     - ``doc/architecture/diagrams/bridge-flow.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/bridge_flow.rst``
     - Secuencia de formulario, escucha, sesión y proceso
     - UPDATE
     - ``doc/architecture/bridge-flow.rst``
     - Conservar RID, token, SHA privado y límites de F04.
   * - ``doc/channel/bridge_flow.svg``
     - Representación gráfica de Secuencia de formulario, escucha, sesión y proceso
     - UPDATE
     - ``doc/architecture/diagrams/bridge-flow.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/build-dependencies.rst``
     - Registrar componentes, metadatos y dependencias candidatas
     - MERGE
     - ``doc/engineering/dependency-register.rst``
     - No confundir recepción de bytes con admisión.
   * - ``doc/channel/build-engineering.rst``
     - Recuperar cadena de construcción y condiciones BLD01–BLD07
     - SPLIT
     - ``doc/engineering/build-engineering.rst``
     - Separar arquitectura de build, procedimientos y resultados.
   * - ``doc/channel/build.puml``
     - Representación gráfica de Construcción y recuperación de candidatos por perfil
     - MOVE
     - ``doc/engineering/diagrams/build.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/build.rst``
     - Construcción y recuperación de candidatos por perfil
     - SPLIT
     - ``doc/engineering/build.rst``
     - Los resultados de reproducción pertenecen a calidad.
   * - ``doc/channel/build.svg``
     - Representación gráfica de Construcción y recuperación de candidatos por perfil
     - MOVE
     - ``doc/engineering/diagrams/build.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/catalog.rst``
     - Renovación de sesión, paginación y catálogo
     - SPLIT
     - ``doc/analysis/catalog.rst``
     - Distinguir capacidades observadas, reglas y mecanismos HTTP.
   * - ``doc/channel/channel.puml``
     - Representación gráfica de Componentes, ciclo de vida y flujos recuperados de Roku
     - MOVE
     - ``doc/architecture/diagrams/channel.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/channel.svg``
     - Representación gráfica de Componentes, ciclo de vida y flujos recuperados de Roku
     - MOVE
     - ``doc/architecture/diagrams/channel.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/deadline.rst``
     - Presupuesto temporal y propiedad de sesión
     - SPLIT
     - ``doc/architecture/deadline.rst``
     - No interpretar parámetros de código como latencia medida.
   * - ``doc/channel/decompilation.puml``
     - Representación gráfica de Recuperación CIL/C# y cobertura por token
     - MOVE
     - ``doc/engineering/diagrams/decompilation.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/decompilation.rst``
     - Recuperación CIL/C# y cobertura por token
     - SPLIT
     - ``doc/engineering/reverse-engineering.rst``
     - No publicar fuentes privadas; conservar nivel de cobertura y límites.
   * - ``doc/channel/decompilation.svg``
     - Representación gráfica de Recuperación CIL/C# y cobertura por token
     - MOVE
     - ``doc/engineering/diagrams/decompilation.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/desktop.rst``
     - Reconstruir componentes Desktop, instalación y comunicaciones
     - SPLIT
     - ``doc/architecture/desktop.rst``
     - La lectura de 8656d3b no equivale a ejecución vigente.
   * - ``doc/channel/desktop_check.puml``
     - Representación gráfica de Contrastar fuentes, metadatos y ejecutables
     - MOVE
     - ``doc/quality/diagrams/desktop-check.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/desktop_check.rst``
     - Contrastar fuentes, metadatos y ejecutables
     - MOVE
     - ``doc/quality/desktop-check.rst``
     - No confundir equivalencia de firmas con equivalencia funcional.
   * - ``doc/channel/desktop_check.svg``
     - Representación gráfica de Contrastar fuentes, metadatos y ejecutables
     - MOVE
     - ``doc/quality/diagrams/desktop-check.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/desktop_delta.rst``
     - Contratos Desktop, recurso, build, D04 y F04
     - SPLIT
     - ``doc/architecture/desktop-delta.rst``
     - Separar resultados PE, estados históricos y correcciones no activas; inc-0015 privado.
   * - ``doc/channel/duration.puml``
     - Representación gráfica de Flujo de estimación de duración, rangos y ETag
     - UPDATE
     - ``doc/architecture/diagrams/duration.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/duration.rst``
     - Flujo de estimación de duración, rangos y ETag
     - UPDATE
     - ``doc/architecture/duration.rst``
     - H04 visible no implica cabeceras HTTP nativas ni continuidad PTS.
   * - ``doc/channel/duration.svg``
     - Representación gráfica de Flujo de estimación de duración, rangos y ETag
     - UPDATE
     - ``doc/architecture/diagrams/duration.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/epochs.rst``
     - Vigencia, generaciones y eventos tardíos
     - SPLIT
     - ``doc/analysis/behavior-models.rst``
     - Distinguir estado del dominio de variable de generación.
   * - ``doc/channel/external.rst``
     - Conciliar distribución externa D con B
     - MOVE
     - ``doc/engineering/external-reconciliation.rst``
     - Preservar dos poblaciones de 164 cuerpos y metadatos separados.
   * - ``doc/channel/flows.rst``
     - Componentes, ciclo de vida y flujos recuperados de Roku
     - SPLIT
     - ``doc/architecture/current-flows-persistence-and-operations.rst``
     - Separar contexto/actores, caso de uso, implementación y hallazgos F01/F02.
   * - ``doc/channel/groups.rst``
     - Grupos HLS y cancelación de sondeo
     - SPLIT
     - ``doc/architecture/groups.rst``
     - Retener prueba independiente y condiciones de cancelación.
   * - ``doc/channel/installer.rst``
     - Descarga, respuestas y versión de recurso
     - SPLIT
     - ``doc/architecture/installer.rst``
     - Distinguir descarga local, selección y actualización productiva.
   * - ``doc/channel/installer_contracts.rst``
     - Contratos recuperados de selección de paquetes y cierre
     - SPLIT
     - ``doc/requirements/installer-contracts.rst``
     - No convertir observaciones en requisito aprobado; enlazar evidencia D04.
   * - ``doc/channel/installer_flow.puml``
     - Representación gráfica de Secuencia de tareas, estado, cierres y publicación
     - UPDATE
     - ``doc/architecture/diagrams/installer-flow.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/installer_flow.rst``
     - Secuencia de tareas, estado, cierres y publicación
     - UPDATE
     - ``doc/architecture/installer-flow.rst``
     - D04 candidato no es autenticidad OTA ni ejecución STA.
   * - ``doc/channel/installer_flow.svg``
     - Representación gráfica de Secuencia de tareas, estado, cierres y publicación
     - UPDATE
     - ``doc/architecture/diagrams/installer-flow.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/lab.rst``
     - Experimento de cancelación de segmentos y recursos
     - MOVE
     - ``doc/quality/experiments/lab.rst``
     - Conservar descriptores, entorno y condición experimental.
   * - ``doc/channel/languages.rst``
     - Contratos recuperados de selección de audio
     - SPLIT
     - ``doc/requirements/audio-selection.rst``
     - Ordinal/PID no es identidad universal ni política aprobada.
   * - ``doc/channel/managed-build-admission.rst``
     - Admisión de entradas y salidas administradas
     - UPDATE
     - ``doc/engineering/managed-build-admission.rst``
     - Conciliar SDK/net48 2/2 y autoridades de nueva construcción.
   * - ``doc/channel/managed.rst``
     - Inventario PE/CLR/CIL y grafo de llamadas
     - SPLIT
     - ``doc/engineering/managed-inventory.rst``
     - Lectura de cuerpos no demuestra alcanzabilidad ni ejecución.
   * - ``doc/channel/media.rst``
     - Recorridos Live y VOD, concurrencia y recursos
     - SPLIT
     - ``doc/architecture/media.rst``
     - Separar capacidades, casos de uso y realización técnica.
   * - ``doc/channel/network.rst``
     - Contratos HTTP, datos, persistencia y concurrencia
     - SPLIT
     - ``doc/architecture/network.rst``
     - No inferir servicios vivos, datos válidos o autenticidad.
   * - ``doc/channel/operational-profiles.rst``
     - Perfiles AP01–AP05 y restauración privada
     - UPDATE
     - ``doc/engineering/operational-profiles.rst``
     - Cinco permisos independientes; no activar propuesta npm.
   * - ``doc/channel/ota.rst``
     - Interacción de actualización, vigencia y expiración
     - SPLIT
     - ``doc/architecture/ota.rst``
     - Preservar fail-closed, X01 deshabilitada y frontera productiva.
   * - ``doc/channel/ownership.puml``
     - Representación gráfica de Secuencia de formulario, escucha, sesión y proceso
     - UPDATE
     - ``doc/architecture/diagrams/ownership.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/ownership.svg``
     - Representación gráfica de Secuencia de formulario, escucha, sesión y proceso
     - UPDATE
     - ``doc/architecture/diagrams/ownership.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/package-admission.rst``
     - Fachada de empaquetado y admisión experimental
     - UPDATE
     - ``doc/engineering/package-admission.rst``
     - Propuestas brs/bsc no equivalen a adjudicación.
   * - ``doc/channel/pipes.rst``
     - Tuberías, codificadores y retiro de procesos
     - SPLIT
     - ``doc/architecture/pipes.rst``
     - Distinguir propietario de recurso, proceso y respuesta.
   * - ``doc/channel/player_integration.rst``
     - Ciclo de reproducción y relación VideoPlayer/Task
     - UPDATE
     - ``doc/architecture/player-integration.rst``
     - SK, AT y AS no prueban atomicidad SceneGraph ni ejecución física.
   * - ``doc/channel/probe.rst``
     - Experimento de cancelación del sondeo de codecs
     - MOVE
     - ``doc/quality/experiments/probe.rst``
     - No extender el resultado al entorno nativo.
   * - ``doc/channel/provenance.rst``
     - Procedencia e identidades ART-001–ART-004
     - MOVE
     - ``doc/engineering/provenance.rst``
     - Conservar huellas de artefactos y custodia separada.
   * - ``doc/channel/reach.rst``
     - Alcanzabilidad léxica, despacho y reconstrucción Roku
     - SPLIT
     - ``doc/engineering/reach.rst``
     - No confundir referencias léxicas con llamadas resueltas; separar regresiones y arquitectura.
   * - ``doc/channel/rebuild.rst``
     - Recompilación histórica y contraste de firmas
     - SPLIT
     - ``doc/engineering/rebuild.rst``
     - Separar receta, condiciones y evidencia; no afirmar igualdad PE.
   * - ``doc/channel/recovery.rst``
     - Continuidad y recuperación de investigación
     - SPLIT
     - ``doc/project-management/continuity-plan.rst``
     - Separar receta técnica de recuperación de estado de proyecto.
   * - ``doc/channel/selector.rst``
     - Selección de audio y relación productor/reproductor
     - SPLIT
     - ``doc/architecture/selector.rst``
     - No reclasificar A02–A05 directos y A09.
   * - ``doc/channel/session_race.rst``
     - Propiedad, lecturas concurrentes y retiro
     - UPDATE
     - ``doc/architecture/session-race.rst``
     - F04 adaptado, respuestas tardías y STA pendiente.
   * - ``doc/channel/structure.rst``
     - Inventario estructural de canal y auxiliares
     - SPLIT
     - ``doc/architecture/current-architecture.rst``
     - El grafo léxico no demuestra cobertura de comportamiento.
   * - ``doc/channel/subtitles.rst``
     - Comportamiento recuperado de subtítulos y liberación
     - SPLIT
     - ``doc/requirements/subtitle-contracts.rst``
     - Separar reglas funcionales, temporales y verificación.
   * - ``doc/channel/toolchain.rst``
     - Herramientas, dependencias, perfiles y custodia X02
     - SPLIT
     - ``doc/engineering/toolchain.rst``
     - 250/287 por recibos; falta de recibo no prueba ausencia global.
   * - ``doc/channel/transports.rst``
     - Transporte y ciclo de vida de recursos
     - SPLIT
     - ``doc/architecture/transports.rst``
     - Distinguir contratos recuperados, pruebas y límites de sockets reales.
   * - ``doc/channel/ts_proxy.puml``
     - Representación gráfica de Proxy TS, PMT, inventario, selección y entrega
     - UPDATE
     - ``doc/architecture/diagrams/ts-proxy.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/ts_proxy.rst``
     - Proxy TS, PMT, inventario, selección y entrega
     - UPDATE
     - ``doc/architecture/ts-proxy.rst``
     - Actualizar diagrama primera PMT; T10/AT05 no acreditan entrega nativa.
   * - ``doc/channel/ts_proxy.svg``
     - Representación gráfica de Proxy TS, PMT, inventario, selección y entrega
     - UPDATE
     - ``doc/architecture/diagrams/ts-proxy.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/upstream.puml``
     - Representación gráfica de Conciliación transversal de flujos y propiedad
     - MOVE
     - ``doc/architecture/diagrams/upstream.puml``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/upstream.rst``
     - Conciliación transversal de flujos y propiedad
     - SPLIT
     - ``doc/architecture/upstream.rst``
     - Conservar las tres identidades de blob y decisiones; no repetir fetch.
   * - ``doc/channel/upstream.svg``
     - Representación gráfica de Conciliación transversal de flujos y propiedad
     - MOVE
     - ``doc/architecture/diagrams/upstream.svg``
     - Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.
   * - ``doc/channel/windows_hls.rst``
     - Caracterización de discontinuidades y segmentos HLS
     - SPLIT
     - ``doc/quality/experiments/windows-hls.rst``
     - Extraer representación arquitectónica sin duplicar pruebas.
   * - ``doc/channel/workspace-evolution.rst``
     - Integridad de evidencia y evolución de autoridades
     - SPLIT
     - ``doc/standards/verification-and-evidence.rst``
     - BLD07 no se autoautoriza; preservar políticas, digest y revisiones.
   * - ``doc/conf.py``
     - Configuración Sphinx y tema Furo
     - PRESERVE
     - ``doc/conf.py``
     - Validar dependencias y no inventar versiones.
   * - ``doc/index.rst``
     - Navegación y autoridad documental
     - UPDATE
     - ``doc/index.rst``
     - No retirar entradas antes de reconciliar toctree y etiquetas.
   * - ``doc/project_manager/continuity/verify.rst``
     - Verificación independiente de recuperación
     - MOVE
     - ``doc/quality/recovery-verification.rst``
     - Conservar identidad y denominadores.
   * - ``doc/project_manager/continuity/x01-add0001-confirmation.rst``
     - Confirmación dirigida ADD-0001
     - ARCHIVE
     - ``doc/project-management/continuity/x01-add0001-confirmation.rst``
     - No ampliar autorización X01.
   * - ``doc/project_manager/continuity/x01-roku-confirmation.rst``
     - Confirmación bilateral X01
     - ARCHIVE
     - ``doc/project-management/continuity/x01-roku-confirmation.rst``
     - Conservar estado deshabilitado.
   * - ``doc/project_manager/dashboard.rst``
     - Tablero de entregas, responsabilidades y pendientes
     - SPLIT
     - ``doc/project-management/execution-register.rst``
     - Separar ejecución histórica de estado efectivo.
   * - ``doc/project_manager/governance.rst``
     - Autoridad Git G01 y reglas de commit
     - MOVE
     - ``doc/standards/git-branches-commits-and-hooks.rst``
     - Mantener autoridad y firmas de identidad.
   * - ``doc/project_manager/index.rst``
     - Navegación de gestión del proyecto
     - UPDATE
     - ``doc/project-management/index.rst``
     - Conservar accesibilidad y etiquetas.
   * - ``doc/project_manager/lessons-learned/continuous-integration.rst``
     - Lección TTQA adaptada y Quality Gates
     - MOVE
     - ``doc/project-management/lessons-learned/continuous-integration.rst``
     - Conservar XPR-LL-0001 y SHA de fuente.
   * - ``doc/project_manager/lessons-learned/publication.rst``
     - Lección de recuperación entre sesiones
     - MOVE
     - ``doc/project-management/lessons-learned/publication.rst``
     - No implica autorización de escritura remota.
   * - ``doc/project_manager/lessons-learned/quality.rst``
     - Lecciones de pruebas, recursos y propiedad
     - SPLIT
     - ``doc/quality/verification-model.rst``
     - Distinguir hallazgo, prueba, obligación y lección.
   * - ``doc/project_manager/objectives.rst``
     - Objetivos O1–O3 del proyecto
     - SPLIT
     - ``doc/business/business-objectives.rst``
     - No inventar estrategia comercial ni necesidades validadas.
   * - ``doc/project_manager/repository-management.rst``
     - Persistencia y destino de escritura
     - SPLIT
     - ``doc/project-management/repository-branches.rst``
     - Conciliar G02 con autorización local; conservar restricciones.
