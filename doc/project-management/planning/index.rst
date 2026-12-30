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

Uso del PMBOK 8 en la inspección de XPR
---------------------------------------

La revisión temática cotejó el índice general y el texto extraído del
PDF de 386 páginas. Los localizadores siguientes son páginas físicas
del PDF, no la numeración impresa de cada parte. Esta síntesis no
reproduce texto, tablas, figuras ni el archivo fuente; no sustituye
la lectura detallada de cada proceso. Las correspondencias son una
adaptación a XPR, no una autorización nueva.

* Estándar, secciones 1–4 (pp. 23–92): los fundamentos, entrega de
  valor, principios y ciclo de vida se aplican al distinguir el valor
  del incremento de la cantidad de tareas, responsabilizar a dueños
  verificables y elegir la cadencia según el tipo de evidencia.
  Las pp. 44 y 81 ayudan a distinguir funciones de coordinación y el
  enfoque adaptativo; no asignan roles de XPR ni mandan una cadencia fija.
* Guía, secciones 1 y 2 (pp. 101–199): relacionar los siete dominios
  con decisiones concretas. Gobernanza (p. 107): conservar compuertas
  y autoridades. Alcance (p. 132, en particular pp. 135–137): desglosar
  un resultado en PBI, criterio y tarea sin cambiar el universo
  histórico. Calendario (p. 144): ordenar por dependencia y valor.
  Finanzas (p. 155): identificar tiempo y capacidad consumidos,
  sin inferir presupuesto aprobado. Interesados (p. 164): distinguir
  quién aporta evidencia de quién acepta. Recursos (p. 176): controlar
  trabajo simultáneo con disponibilidad real. Riesgo (p. 189):
  registrar exposición, responsable y condición de escalamiento.
* Guía, secciones 3–5 (pp. 200–312): ajustar el proceso al contexto,
  identificar qué entra a cada decisión y verificar qué sale; usar
  medidas, revisión y representación que respondan a una pregunta
  concreta. No adoptar todas las herramientas ni crear otro tablero.
* Apéndices (pp. 313–355): los apartados de colaboradores y evolución
  contextualizan la fuente; PMO, inteligencia artificial y adquisiciones
  orientan la coordinación, revisión humana y custodia de dependencias.
  No prueban que XPR tenga PMO, autorización de agentes o una compra
  aprobada. Referencias, glosario e índice (desde p. 356) se usan para
  localizar términos, no como criterios de aceptación.

Inspección activada por eventos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Al cambiar una revisión, dependencia, pronóstico de capacidad,
resultado de control o disposición de Dirección, Project Manager
Agile reevalúa la fila afectada del Sprint Backlog y su vínculo RTM
antes de despachar más trabajo. Anota en su registro existente el
hecho que disparó la inspección, la revisión y la evidencia, el
impacto en valor, dueño y criterio, y la siguiente decisión. Si
una ruta queda bloqueada, delimita el impedimento y conserva el
trabajo paralelo listo; no reabre toda la tanda.

Al terminar el incremento, Calidad reproduce el criterio con la
revisión y el entorno registrados. La Definition of Done documenta
lo que efectivamente terminó; sólo Dirección otorga la aceptación
reservada. Un evento sin cambio de disposición no crea filas
duplicadas. Esta práctica adapta el seguimiento de las áreas de
enfoque del Estándar (sección 4.5, pp. 87–92) y el ajuste del proceso
de la Guía (sección 3, pp. 200–209).

Delimitación evolutiva de identidad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La directiva de Dirección (30 de diciembre, 00:14) separa el
AS-IS técnico, el TO-BE vigente sin login ni perfiles y las
opciones de evolución. El Sprint Goal conserva la operación
Roku autónoma con contexto local predeterminado del proveedor/
configuración, sin exigir userId para persistencia local. La
revisión y asignación del criterio corresponde a las claves
existentes UX-01, UX-05, RES-01, HOME-01 y SEC-01; no crear un
backlog paralelo ni un requisito nuevo.

Autenticación propia, perfiles múltiples/infantil, preferencias
por perfil y sincronización remota son posibilidades de producto
que requieren decisión de Dirección, análisis de valor/riesgo,
requisitos y priorización independientes antes de implementar.
No son entregables del sprint ni prerrequisitos de LAB-0013.
El modelo conceptual de fronteras se conserva en
:doc:`/architecture/roku-task-domains`. La definición de terminado
del trabajo actual exige persistencia, aislamiento y renovación
técnica sin login, no un sistema de usuarios a futuro. Mantener
la RTM como VISTA PREVIA mientras el ancestro requerido no se
resuelva; no modificar los antecedentes por esta aclaración.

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
