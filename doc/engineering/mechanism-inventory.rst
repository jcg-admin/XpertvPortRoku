.. _xpr-engineering-mechanism-inventory:

========================
Inventario de mecanismos
========================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Mecanismos existentes con responsabilidades comprobables, no equivalentes a cobertura integral.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Mecanismo
     - Responsabilidad
     - Autoridad
   * - research/structure.py
     - Relaciones y destinos declarados
     - :doc:`/channel/structure`
   * - research/bridge_roles.py / installer_roles.py
     - Roles por método y localizadores
     - :doc:`/channel/bridge_flow`; :doc:`/channel/installer_flow`
   * - research/provenance.py
     - Correspondencia de originales y árboles
     - :doc:`/channel/provenance`
   * - build/toolchain/acquire_x02.py
     - Recepción de originales; duplicados candidato
     - :doc:`/channel/operational-profiles`
   * - research/workspace.py
     - Identidades y preservación BLD07
     - :doc:`/channel/workspace-evolution`
   * - build_document_baseline.py / check_document_baseline.py
     - Inventario y validación estática
     - :doc:`/engineering/semantic-baseline`

No se atribuye ejecución completa a esta descripción.
