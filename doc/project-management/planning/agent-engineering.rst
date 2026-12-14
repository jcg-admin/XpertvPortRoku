.. _xpr-agent-engineering-planning:

Ingeniería de agentes y planificación
=====================================

:Estado: candidato de Coordinación; sin activación institucional.

Responsabilidades
-----------------

La gestión reside en ``doc/project-management/``. Las Skills existentes
establecen procedimientos, los roles delimitan responsabilidades y el
contexto conserva autoridades. ``.agents/tools/`` contiene el catálogo
operativo y herramientas nuevas sólo cuando no exista un mecanismo
reutilizable. ``.agents/schemas/`` define estados de ejecución y sus
referencias; ``.agents/workflows/`` modela transiciones y condiciones.
Los esquemas de planificación se mantienen en ``planning/schemas/``.

Investigación y evidencia
-------------------------

Las investigaciones nuevas se organizan por finalidad dentro de
``.agents/workspace/``; las ejecuciones y experimentos pertenecen al
workspace correspondiente. La identidad del agente es metadato, no ruta.
El conocimiento derivado reside en ``doc/knowledge-base/`` y las herramientas
reutilizables en ``.agents/tools/``. Las fuentes de planificación permanecen
en esta área. Los traslados se cualifican por lotes y no cambian Ownership.
Los registros de custodia fijados a revisiones Git conservan su identidad.

Evolución adaptativa
--------------------

Plan-Execute-RePlan y ReAct orientan la ejecución; el grafo de dependencias
y los verificadores evalúan precondiciones observables. La selección
requiere autoridad y no implica autorización de modificación, instalación
ni promoción. Un resultado aceptado no regresa al plan sin nueva hipótesis.
Context Engineering y carga progresiva reutilizan las Skills y el índice
existente; los modelos RAG, selección aprendida y planificación simbólica
son hipótesis a evaluar, no componentes desplegados. TDD, verificación
independiente, Git y Handoff preservan la calidad y continuidad.

El registro de infraestructura concilia PLN, AGT y AIE. Se conserva la
trazabilidad de las 58 entradas y se refina el trabajo por oleadas, sin
convertir cada entrada en una asignación ni limitar el Product Backlog
integral a esta población. El modelo de ejecución candidato no controla
agentes de manera autónoma.

Preparación de la siguiente oleada
----------------------------------

El documento metodológico entregado por Dirección se conserva por
identidad en el workspace de agent-engineering, ejecución
``coord-as-is-readiness``. Su conciliación registra las 24 entradas AIE,
las 12 herramientas candidatas y los ocho experimentos sin ejecutarlos
por declaración. Se conservan PMBOK 8, Agile/Kanban, Plan-Execute-RePlan,
Context Engineering, Skills y Tools, ReAct, TDD y Evaluator-Optimizer,
Knowledge Graph/RAG, Learning by Doing y Git/Handoff.

El contexto de tarea separa siete capas: autoridad, proyecto, rol,
tarea, Skill, evidencia y ejecución. La carga L0–L4 pasa de identidad a
catálogo, contexto pertinente, documento completo y originales. Las
restricciones de autoridad se cargan siempre; las capas de recuperación
no las sustituyen. El estado de ejecución referencia PBI y tareas, no
duplica su definición. El plan, pasos previos, replanificación y cierre
se preservan en el workspace; no se simula un runtime autónomo.

La selección requiere precondiciones, dependencias, recursos,
Assignment, Ownership, adjudicación y capacidad. Las vistas de
refinamiento no son autorización. Una falla parcial no bloquea otras
tareas independientes. El productor no se autoacepta: los hallazgos
se clasifican como defecto demostrado, brecha de cualificación, Spike,
impedimento, alternativa descartada o riesgo. DoD exige evidencia,
referencias RST/PlantUML, actualización de registros y recuperación
cuando corresponda. Trazas locales describen observaciones y resultados,
no razonamiento privado. Nunca se conecta a Datadog.

La política inicial es determinista y verificable, sin aprendizaje de
pesos. Imitation Learning reutiliza ejemplos cualificados; exploración
y explotación se ajustan a incertidumbre y madurez; no se fija cuota
arbitraria. Los experimentos comparativos requieren línea base,
variables controladas, oráculo independiente y costos observados.
No se usa recompensa que compense incumplimientos de seguridad,
identidad, autoridad u Ownership. El índice actual y el futuro grafo
son derivados y no sustituyen la evidencia original.

Consultar ``backlog/product-backlog.json`` para la preparación AS-IS.
Se concilia la población contractual, sin afirmar que el Product
Backlog de transición esté completo. No se habilita TO-BE ni se
emiten despachos en este incremento. Las rutas de investigación nuevas
pertenecen a workspaces por finalidad; la migración restante no se
da por terminada. La herramienta ``.agents/tools/work_intake.py``
verifica la preparación y genera paquetes de contexto de sólo lectura;
no verifica una autorización externa ni modifica estado operativo.


Recepción de estados AS-IS y resolución SCHEMA-PBI-01
-----------------------------------------------------

El esquema de ejecución 0.1.0 sólo admitía identificadores PLN, aunque
la planificación AS-IS ya había definido sus propios PBI. El esquema
candidato 0.2.0 acepta ambos espacios de identidad. La herramienta
``.agents/tools/execution_state.py`` comprueba además la pertenencia a
los registros y la relación tarea/PBI/agente del refinamiento. La
validación no confiere autoridad ni aceptación, no altera el Workflow
0.1.0 declarado por los estados originales y no reescribe los estados
históricos. El impedimento se corrige en el contrato de Coordinación;
la adjudicación de las tareas sigue siendo independiente.
