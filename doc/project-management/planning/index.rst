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

Responsabilidad y trazabilidad del incremento
----------------------------------------------

XPR-COORD-01 mantiene Product Backlog, Sprint Backlog, tablero y RTM
a través del perfil Project Manager Agile, distinto de Documentación
y Calidad. Conserva los registros antes y después de cada incremento,
ligando criterio, evidencia, aceptación y paso siguiente. Los frentes
técnicos preparan sus tareas; Calidad reproduce de manera independiente.
Dirección conserva la decisión de alcance y aceptación. Las fuentes
vigentes del Sprint y del desglose modular alimentan la RTM; no se
crea otro tablero ni se cambia la población histórica.

La `fe de erratas de PMI
<https://www.pmi.org/-/media/pmi/documents/public/pdf/pmbok-standards/pg8-errata---second-printing.pdf#page=2>`_ para PMBOK 8 documenta el desglose del alcance ágil en el
Product Backlog y su seguimiento iterativo. La `Guía Scrum <https://scrumguides.org/scrum-guide.html>`_ distingue
el orden del Product Backlog del plan del Sprint Backlog. Se aplican
como orientación, no como adopción formal de Scrum.

Desglose por valor y capacidad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Vincula el valor esperado y el objetivo del Sprint con una capacidad o
PBI existente. Si ayuda a delimitar el alcance, distingue la épica o
funcionalidad de la historia que expresa el resultado observable.
Desglosa la historia y su criterio en una tarea ejecutable del Sprint.
Conserva los identificadores y enlaces de trazabilidad existentes; no
hace falta crear niveles o registros para cada cambio pequeño.

La Definition of Done compartida exige evidencia reproducible del
criterio, revisión independiente, trazabilidad y límites explícitos
del entorno, incluidas las comprobaciones ``NOT_RUN``. Distingue ese
resultado técnico de la aceptación de Dirección: un incremento
verificado localmente no acredita ejecución física ni cierra el PBI.

Limita el trabajo en curso según capacidad real de implementación
y revisión, dependencias satisfechas y rutas que no se solapan.
No abras más tareas por disponibilidad nominal de agentes. Registra
bloqueos y el siguiente control en las fuentes existentes; una tarea
bloqueada sigue ocupando capacidad mientras no se reasigne o
suspenda expresamente. No se abre otro tablero.

Dirección señaló como referencia las páginas 44, 81 y 135–137 de su
copia de PMBOK 8. No se verificó esa edición completa en este alcance;
las reglas anteriores describen cómo aplicar la práctica en XPR,
no una transcripción ni una afirmación sobre esas páginas.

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
