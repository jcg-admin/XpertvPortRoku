.. _xpr-architecture-current-flows-persistence-and-operations:

=========================================
Flujos, persistencia y operación vigentes
=========================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los detalles permanecen en las autoridades existentes mientras se revisan sus cortes. Cada flujo diferencia recorrido, persistencia y frontera experimental.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Flujo
     - Recorrido y recursos
     - Detalle
   * - Inicio y sesión
     - MainScene coordina sesión local y renovación; registro Roku
     - :doc:`/architecture/flows-detail`; :doc:`/architecture/network`
   * - Catálogo
     - Página pendiente, confirmación válida de tarea activa; caché
     - :doc:`/analysis/catalog`
   * - VOD
     - VideoPlayer crea tareas de transporte/duración; conserva generaciones y nodos
     - :doc:`/architecture/player-integration`
   * - MPEG-TS
     - TsAudioProxy procesa PAT/PMT, ajusta rangos y entrega bytes
     - :doc:`/architecture/ts-proxy`
   * - Duración
     - VodDurTask lee dos ventanas y calcula intervalo PTS; temporales
     - :doc:`/architecture/duration`
   * - Bridge
     - BridgeTask solicita SID, puente administra Process y carpeta; HLS
     - :doc:`/architecture/bridge-flow`; :doc:`/architecture/session-race`
   * - Instalador
     - Selecciona paquete; tareas y cierre de respuestas
     - :doc:`/requirements/installer-contracts`; :doc:`/architecture/installer-flow`
   * - Construcción
     - Staging, perfiles y recursos identificados
     - :doc:`/engineering/build`

Los diagramas canónicos evolucionan por versión. Las diferencias T06/T07, H04, D04 y F04 se incorporan como recorridos candidatos cualificados en su alcance, no como arquitectura futura sin implementar ni como AS-IS de coord-0031. Git conserva las fuentes y renders anteriores.

Figuras y fuentes versionadas
------------------------------

Las fuentes modificadas tienen una versión nueva; sus SVG anteriores se
retiran de la vista hasta regeneración real. La figura de propiedad conserva
su perspectiva histórica.

Fuente PlantUML ``doc/architecture/diagrams/ts-proxy.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Fuente PlantUML ``doc/architecture/diagrams/duration.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Fuente PlantUML ``doc/architecture/diagrams/bridge-flow.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Fuente PlantUML ``doc/architecture/diagrams/installer-flow.puml``, versión 1.1.0 candidata; SVG pendiente de render.

.. figure:: diagrams/ownership.svg
   :alt: Propiedad y retiro del productor

   Propiedad y retiro del productor; fuente ``architecture/diagrams/ownership.puml``.
