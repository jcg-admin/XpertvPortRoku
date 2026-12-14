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
     - :doc:`/channel/flows`; :doc:`/channel/network`
   * - Catálogo
     - Página pendiente, confirmación válida de tarea activa; caché
     - :doc:`/channel/catalog`
   * - VOD
     - VideoPlayer crea tareas de transporte/duración; conserva generaciones y nodos
     - :doc:`/channel/player_integration`
   * - MPEG-TS
     - TsAudioProxy procesa PAT/PMT, ajusta rangos y entrega bytes
     - :doc:`/channel/ts_proxy`
   * - Duración
     - VodDurTask lee dos ventanas y calcula intervalo PTS; temporales
     - :doc:`/channel/duration`
   * - Bridge
     - BridgeTask solicita SID, puente administra Process y carpeta; HLS
     - :doc:`/channel/bridge_flow`; :doc:`/channel/session_race`
   * - Instalador
     - Selecciona paquete; tareas y cierre de respuestas
     - :doc:`/channel/installer_contracts`; :doc:`/channel/installer_flow`
   * - Construcción
     - Staging, perfiles y recursos identificados
     - :doc:`/channel/build`

Los diagramas históricos no se modifican para hacerlos pasar por actuales. Las diferencias T06/T07, H04, D04 y F04 se registran en :doc:`/architecture/target-architecture-and-evolution`.

Figuras de referencia histórica
------------------------------

Las figuras siguientes conservan los bytes y el contexto de las fuentes
originales. No se consideran diagramas actualizados de las correcciones
candidatas.

.. figure:: ../channel/ts_proxy.svg
   :alt: Proxy TS antes de la actualización T06/T07

   Proxy TS antes de la actualización T06/T07; fuente ``channel/ts_proxy.puml``.

.. figure:: ../channel/duration.svg
   :alt: Estimación de duración

   Estimación de duración; fuente ``channel/duration.puml``.

.. figure:: ../channel/bridge_flow.svg
   :alt: Del formulario al reproductor

   Del formulario al reproductor; fuente ``channel/bridge_flow.puml``.

.. figure:: ../channel/installer_flow.svg
   :alt: Tareas y estado del instalador

   Tareas y estado del instalador; fuente ``channel/installer_flow.puml``.

.. figure:: ../channel/ownership.svg
   :alt: Propiedad y retiro del productor

   Propiedad y retiro del productor; fuente ``channel/ownership.puml``.
