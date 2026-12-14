.. _xpr-architecture-current-architecture:

====================
Arquitectura vigente
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La arquitectura original del informe 8656d3b distingue componentes visuales, tareas y auxiliares Windows. La revisión activa es coord-0031; los componentes se documentan con localizadores y no se atribuye equivalencia integral.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Componente
     - Responsabilidad
     - Autoridad de detalle
   * - MainScene / HomeScreen
     - Sesión, foco y catálogo
     - :doc:`/channel/flows`
   * - VideoPlayer
     - Control de reproducción y tareas
     - :doc:`/channel/player_integration`
   * - ManifestProxy / TsAudioProxy
     - Adaptación de listas y transporte TS
     - :doc:`/channel/media`; :doc:`/channel/ts_proxy`
   * - VodDurTask
     - Estimación por ventanas de rango
     - :doc:`/channel/duration`
   * - BridgeTask / XuperTvBridge
     - Solicitud y relevo multimedia opcional
     - :doc:`/channel/bridge_flow`
   * - XuperTvInstaller
     - Selección, preparación y tareas de instalación
     - :doc:`/channel/installer_flow`

.. figure:: ../channel/channel.svg
   :alt: Vista histórica de componentes

   Vista histórica; fuente PlantUML conservada en channel/channel.puml.

Las aristas son relaciones documentadas, no prueba de ejecución simultánea.
