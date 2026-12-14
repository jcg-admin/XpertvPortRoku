.. _xpr-analysis-capabilities:

=====================
Modelo de capacidades
=====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Capacidad describe una habilidad del sistema, independiente de la clase que la realiza. Las siguientes capacidades se derivan de las fuentes, no equivalen a aceptación de producto.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID candidato
     - Capacidad
     - Evidencia
   * - CAP-01
     - Sesión y renovación
     - :doc:`/analysis/catalog`
   * - CAP-02
     - Navegación y catálogo
     - :doc:`/architecture/flows-detail`
   * - CAP-03
     - Reproducción y recuperación
     - :doc:`/architecture/media`
   * - CAP-04
     - Selección de audio y subtítulos
     - :doc:`/architecture/audio`; :doc:`/requirements/subtitle-contracts`
   * - CAP-05
     - Estimación de duración y seek
     - :doc:`/architecture/duration`
   * - CAP-06
     - Preparación de paquete y destino
     - :doc:`/requirements/installer-contracts`
   * - CAP-07
     - Relevo multimedia opcional
     - :doc:`/architecture/bridge-flow`

La madurez de cada capacidad depende de su contrato y plataforma. No se infiere N4 integral ni N5.
