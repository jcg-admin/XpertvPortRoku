.. _xpr-project-management-agent-coordination:

=======================
Coordinación de agentes
=======================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Dirección conserva decisiones reservadas; Coordinación recibe, reproduce y concilia; Workers ejecutan dentro de sus Assignment originales. No se crean nuevas asignaciones en esta actividad.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Worker
     - Responsabilidad
     - Última incorporación candidata
   * - W01
     - R01–R05 Roku Engineering
     - inc-0016
   * - W02
     - D01–D05 Desktop Engineering
     - inc-0014; inc-0015 en custodia privada
   * - W03
     - Q01–Q03 Build and Quality Engineering
     - inc-0013; parche aislado no activado

LE-01, LE-02 y LE-03 exigen continuar tareas independientes y preservar avances. La publicación y promoción conservan sus controles. Véase :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`.

Fuentes PlantUML pendientes de render: ``diagrams/continuous-execution.puml``.

El backlog no despachado, las dependencias y las correspondencias de rutas
se controlan en :doc:`worker-activity-control`.
