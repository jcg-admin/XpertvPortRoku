.. _xpr-requirements-business-rules:

==================================
Reglas y restricciones recuperadas
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Las siguientes son restricciones funcionales observadas o candidatas; no constituyen reglas comerciales aprobadas.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID candidato
     - Regla recuperada
     - Evidencia
   * - RR-01
     - Confirmar página solo con respuesta válida de tarea activa
     - :doc:`/analysis/catalog`
   * - RR-02
     - Distinguir inventario desconocido de vacío observado
     - :doc:`/architecture/ts-proxy`
   * - RR-03
     - Rechazar resultado de propietario retirado
     - :doc:`/analysis/epochs-detail`
   * - RR-04
     - Publicar actualización solo con autoridad y validación; fail-closed
     - :doc:`/architecture/desktop-delta`
   * - RR-05
     - No confundir recepción de original con admisión
     - :doc:`/engineering/operational-profiles`

Las reglas de operación de agentes pertenecen a estándares y gestión.
