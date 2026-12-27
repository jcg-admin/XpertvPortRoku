# Operación de XpertvPortRoku

Lee [el contexto](context/common.md), selecciona [responsabilidades](roles/README.md) y recupera la actividad en [el workspace](workspace/README.md). Acuerda el [contrato](context/assignment-template.md) antes de compartir archivos de trabajo. Las rutas operativas se expresan desde la raíz del repositorio.

El modelo adapta la [coordinación de ehangor](https://github.com/NestorMonroy/ehangor/tree/d852635604a71fa16e88d8aa9ab77936d167db03/.agents) y la trazabilidad de TTQA. De ehangor se consultaron contexto, asignación, recuperación, análisis estático de referencia, manifiesto de revalidación, preservación, verificador y coordinación. En XpertvPortRoku prevalecen las [autoridades del proyecto](../doc/project-management/index.rst).

Usa únicamente los procedimientos pertinentes a la actividad.

- [Recuperación](skills/workspace-recovery/SKILL.md) y [verificación independiente](skills/workspace-verification/SKILL.md).
- [Procedencia](skills/artifact-provenance/SKILL.md), [análisis de ensamblados](skills/reverse-engineering/SKILL.md) y [conciliación](skills/source-reconciliation/SKILL.md).
- [Caracterización](skills/behavioral-characterization/SKILL.md) y [cualificación](skills/artifact-qualification/SKILL.md).
- [Preservación por hito](skills/findings-preservation/SKILL.md) y [publicación](skills/git-workflow/SKILL.md).

Para desarrollo productivo empieza por [TDD y depuración](skills/test-driven-development/SKILL.md)
o [refactorización](skills/modular-refactoring/SKILL.md); el perfil del encargo
enlaza el procedimiento técnico pertinente. Un perfil versionado se recupera
desde Git para un encargo temporal, no mantiene un agente activo. Registra el
SHA, el perfil y las Skills leídas en el contrato que ya existe.

La [planificación adaptativa](../doc/project-management/planning/index.rst) reside en la única raíz de gestión documental. Consulta los destinos efectivos; no uses localizadores de revisiones previas como rutas operativas.

## Infraestructura candidata de ejecución

- [Catálogo de herramientas](tools/catalog.json): reutiliza automatizaciones existentes.
- [Esquema de estado](schemas/execution-state.schema.json): referencia identidades de planificación.
- [Flujo Plan-Execute-RePlan](workflows/plan-execute-replan.json): modelo candidato, no concede autoridad.
- [Backlog de infraestructura](../doc/project-management/planning/backlog/coordination-backlog.json): refinamiento de Coordinación, no instrucción para Workers.

Los productos de investigación nuevos se organizan por finalidad y ejecución dentro de `.agents/workspace/`. La identidad del agente es metadato de procedencia. No se trasladan expedientes existentes sin cualificar sus consumidores y recuperación.

El control inicial se ejecuta con `python -B .agents/tools/planning_control.py check`.
Sus resultados son diagnósticos sobre declaraciones del backlog, no una
validación de autoridad ni un permiso de ejecución.
