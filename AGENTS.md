# XpertvPortRoku

Antes de trabajar revisa el tablero en [`doc/project-management/dashboard-detail.rst`](doc/project-management/dashboard-detail.rst)
y el estado Git local. No se requiere conexión con GitHub para la ingeniería
local de Coordinación. Aplica la autoridad obligatoria de Git en
[`doc/standards/governance-detail.rst`](doc/standards/governance-detail.rst) y la Skill .agents/skills/git-workflow/SKILL.md
a cada incremento, incluidos los de subagentes y herramientas. Usa Tim Pope
en inglés y las cuatro variables explícitas del documento. No uses
Conventional Commits, reescritura publicada ni force push.

Conserva la procedencia Git y los avisos de los ZIP y EXE de referencia.
No materialices de nuevo las rutas raíz retiradas por Dirección. Usa datos
sintéticos y evita secretos.
Documenta en español de México con reStructuredText, Sphinx, Furo y PlantUML
con SVG. Ejecuta las comprobaciones independientes de [`doc/quality/recovery-verification.rst`](doc/quality/recovery-verification.rst). Distingue resultados simulados de pruebas físicas.

Para investigaciones concurrentes delimita archivos compartidos, coordina
las ediciones y valida cada lote y su combinación. Conserva pruebas de la
falla y la corrección según L03 en [`doc/quality/quality-detail.rst`](doc/quality/quality-detail.rst).

Aplica G02 de [`doc/project-management/repository-management-detail.rst`](doc/project-management/repository-management-detail.rst) únicamente
cuando exista una operación de publicación remota autorizada. La ingeniería
local no requiere origin, fetch, push ni aprobación de publicación.

La planificación reside en doc/project-management/planning/. Para nuevas
investigaciones utiliza .agents/workspace/ y la finalidad de la actividad, no
la identidad del agente, como organización de rutas. Consulta .agents/README.md.

Para código Roku, incluidas las pruebas, fixtures y mocks propios escritos en
BrightScript o BrighterScript, aplica
[la norma de nombres de Roku](doc/standards/roku-naming.rst).
No apliques convenciones de Python a esos archivos ni renombres contratos
externos o evidencia histórica. Revisa las altas y renombres en el índice Git
antes de confirmar, junto con sus referencias activas.

## Coordinación y continuidad

Usa las especialidades de [.agents/roles/](.agents/roles/README.md) y la
[disposición vigente](doc/project-management/planning/coordination-continuity.rst).
XPR-COORD-01 coordina los frentes y autoriza la integración local según sus
criterios; los agentes existentes pueden asumir trabajo concurrente con rutas
delimitadas. No se reactivan los despachos históricos. No dupliques roles ni
instrucciones en configuraciones de proveedor.
Para ambigüedad de requisitos o cambios de frontera usa los perfiles de
Análisis de negocio y Revisión de arquitectura bajo Coordinación.
Project Manager conserva backlog y RTM; Dirección decide el alcance
y la aceptación. Calidad verifica de forma independiente.

Continúa en el checkout íntegro de la revisión adjudicada. No sobrescribas
cambios ajenos ni reconstruyas un entorno que ya esté disponible. Si falta,
recupera una base exacta desde la rama o la custodia autorizada y aplica sólo
los incrementos verificados. La disposición vigente distingue continuidad Git
de custodia, autoridad de publicación y decisiones reservadas a Dirección.
