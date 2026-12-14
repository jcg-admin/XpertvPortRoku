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

Los productos nuevos se clasifican por propósito: ejecuciones en
``research/runs/``, experimentos reutilizables en ``research/experiments/``
y conocimiento derivado en ``research/knowledge/``. La identidad del
agente permanece en los metadatos. No se crean nuevas raíces por Worker.
El traslado de expedientes existentes se realizará por lotes tras verificar
los consumidores, los hashes de las revisiones originales, los arneses y
los permisos de custodia. No se rompe la genealogía ni se reescriben
manifiestos originales.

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
