.. _xpr-adaptive-planning:

=====================
Planificación Agile
=====================

:Estado: arquitectura de organización adoptada; infraestructura candidata.

La gestión de planificación reside exclusivamente en esta área. Los
registros estructurados y sus esquemas pertenecen a esta raíz; las vistas
se derivan del Product Backlog, sin copias independientes.

La elaboración progresiva combina PMBOK 8, Agile y Kanban con
Plan-Execute-RePlan, Context Engineering, Skills y evaluación independiente.
El registro ``backlog/coordination-backlog.json`` concilia las 58 líneas
PLN, AGT y AIE en 13 PBI candidatos de infraestructura. No representa el
Product Backlog integral ni una instrucción de ejecución. Los Assignments y Ownership históricos se
conservan como procedencia; aplica :doc:`coordination-continuity`.

``schemas/coordination-backlog.schema.json`` define entidades de
planificación. Los esquemas de ejecución residen en ``.agents/schemas/``
y referencian identificadores de planificación, sin redefinirlos.

.. toctree::
   :maxdepth: 1

   agent-engineering
   as-is-documentation
   product-value-control
   product-characterization
   coordination-continuity
   continuity-loss-d05
   requirements-reconciliation
   d05-provisional-coverage
   quality/d05-acl-flags-disposition
   execution-populations
   coordination-portfolio
   directed-coordination-adjudication
   operational-milestone
   post-milestone-continuity
   termination-control
