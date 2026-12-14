.. _xpr-knowledge-base-methodology-work-product-model:

==============================
Modelo de productos de trabajo
==============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Un producto de trabajo puede ser una sección, contrato, vista, prueba o mecanismo. Cada familia tiene una autoridad primaria; las referencias no duplican esa autoridad.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Producto
     - Responsabilidad
     - Autoridad candidata
   * - Objetivo y necesidad
     - Por qué y para quién
     - :doc:`/business/business-objectives`; :doc:`/business/stakeholders-and-needs`
   * - Capacidad, concepto y comportamiento
     - Problema y estados
     - :doc:`/analysis/capabilities`; :doc:`/analysis/behavior-models`
   * - Caso de uso y requisito
     - Resultado esperado; aprobación independiente
     - :doc:`/requirements/use-case-model`; :doc:`/requirements/functional-requirements`
   * - Flujo arquitectónico
     - Realización y recursos
     - :doc:`/architecture/current-flows-persistence-and-operations`
   * - Procedimiento
     - Cómo investigar y construir
     - :doc:`/engineering/reverse-engineering`
   * - Contrato y evidencia
     - Qué se demostró y bajo qué límites
     - :doc:`/quality/qualification-register`
   * - Decisión y registro
     - Autoridad y vigencia
     - :doc:`/architecture/decisions/index`
   * - Norma
     - Obligación y verificación
     - :doc:`/standards/index`

No se atribuye aprobación a los contratos de esta reorganización.

Extensión modular
-----------------

El :doc:`modelo de conocimiento modular <modular-knowledge>` define identidades y recuperación; el :doc:`modelo multidimensional <state-model>` distingue estados. Los registros de gestión se materializan en :doc:`/project-management/registers/index`.
