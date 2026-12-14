.. _xpr-engineering-reverse-engineering:

==================
Ingeniería inversa
==================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

El método recupera estructura, firmas, tokens, cuerpos y relaciones sin ejecutar originales. Los inventarios estáticos se contrastan mediante caracterizaciones de funciones reales y oráculos independientes. Una relación léxica no demuestra llamada efectiva.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Actividad
     - Producto y frontera
   * - Recuperar artefactos
     - Identidad SHA-256, procedencia, modo y revisión; :doc:`/engineering/provenance`
   * - Inspeccionar código y CIL
     - Localizadores y roles; :doc:`/engineering/decompilation-detail`; :doc:`/engineering/managed-inventory`
   * - Reconstruir comportamiento
     - Contratos, estados y secuencias; :doc:`/analysis/behavior-models`
   * - Conciliar fuente
     - Distinguir equivalencia de método, recurso y comportamiento; :doc:`/engineering/source-reconciliation`
   * - Cualificar
     - Prueba discriminante y limitaciones; :doc:`/quality/verification-model`

No redistribuir extracciones restringidas ni confundir decompilación con reconstrucción semántica.

Fuentes PlantUML pendientes de render: ``diagrams/reverse-engineering-workflow.puml``.
