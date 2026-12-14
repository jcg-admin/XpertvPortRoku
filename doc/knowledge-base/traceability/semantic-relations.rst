.. _xpr-knowledge-base-traceability-semantic-relations:

=====================
Relaciones semánticas
=====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Vocabulario candidato adaptado de ehangor. La dirección de las relaciones es explícita y no autoriza el destino.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Relación
     - Origen → destino
     - Significado
   * - DERIVES_FROM
     - Requisito recuperado → flujo/contrato original
     - Derivación con localizador
   * - REALIZES
     - Rutina/componente → comportamiento
     - Implementación identificada
   * - VERIFIES
     - Contrato → comportamiento o condición
     - Prueba de oráculo dentro de alcance
   * - EVIDENCES
     - Evidencia → contrato
     - Resultado reproducible o reportado clasificado
   * - CONSTRAINS
     - Autoridad → operación
     - Restricción efectiva
   * - SUPERSEDES
     - Revisión adjudicada → anterior
     - Sucesión explícita, no eliminación histórica

La matriz de :doc:`/requirements/traceability` instancia estas relaciones. Una relación ausente no se inventa.
