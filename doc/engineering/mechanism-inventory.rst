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
   * - .agents/tools/structure.py
     - Relaciones y destinos declarados
     - :doc:`/architecture/structure-detail`
   * - .agents/tools/bridge_roles.py / installer_roles.py
     - Roles por método y localizadores
     - :doc:`/architecture/bridge-flow`; :doc:`/architecture/installer-flow`
   * - ``.agents/tools/provenance.py`` (histórico; sólo en el commit fijado)
     - Correspondencia histórica de originales y árboles; no es un control vigente
     - :doc:`/engineering/provenance`
   * - build/toolchain/acquire_x02.py
     - Recepción de originales; duplicados candidato
     - :doc:`/engineering/operational-profiles`
   * - .agents/tools/workspace.py
     - Identidades y preservación BLD07
     - :doc:`/standards/workspace-evolution-detail`
   * - build_document_baseline.py / check_document_baseline.py
     - Inventario y validación estática
     - :doc:`/engineering/semantic-baseline`

No se atribuye ejecución completa a esta descripción.
