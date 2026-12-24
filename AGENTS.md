# XpertvPortRoku

Antes de trabajar revisa el tablero en doc/project-management/dashboard-detail.rst
y el estado Git local. No se requiere conexión con GitHub para la ingeniería
local de Coordinación. Aplica la autoridad obligatoria de Git en
doc/standards/governance-detail.rst y la Skill .agents/skills/git-workflow/SKILL.md
a cada incremento, incluidos los de subagentes y herramientas. Usa Tim Pope
en inglés y las cuatro variables explícitas del documento. No uses
Conventional Commits, reescritura publicada ni force push.

Conserva los ZIP y EXE de referencia. Usa datos sintéticos y evita secretos.
Documenta en español de México con reStructuredText, Sphinx, Furo y PlantUML
con SVG. Ejecuta las comprobaciones independientes de doc/quality/recovery-verification.rst. Distingue resultados simulados de pruebas físicas.

Para investigaciones concurrentes delimita archivos compartidos, coordina
las ediciones y valida cada lote y su combinación. Conserva pruebas de la
falla y la corrección según L03 en doc/quality/quality-detail.rst.

Aplica G02 de doc/project-management/repository-management-detail.rst únicamente
cuando exista una operación de publicación remota autorizada. La ingeniería
local no requiere origin, fetch, push ni aprobación de publicación.

La planificación reside en doc/project-management/planning/. Para nuevas
investigaciones utiliza .agents/workspace/ y la finalidad de la actividad, no
la identidad del agente, como organización de rutas. Consulta .agents/README.md.

## Continuidad directa de Coordinación

Desde el 24 de diciembre de 2026, por disposición de Dirección, la ejecución
es exclusiva de XPR-COORD-01. No se reactivan Workers, no se envían despachos
ni se espera una entrega nueva. Consulta el control vigente en
`doc/project-management/planning/coordination-continuity.rst` antes de
retomar el trabajo. Los Assignments, Ownership y despachos previos se
conservan como procedencia histórica, no como instrucciones activas.

## Persistencia local de Coordinación

El repositorio principal es `/mnt/data/XpertvPortRoku/`. Si existe y su estado
es íntegro, continúa allí: no lo sustituyas ni restaures en cada interacción.
Después de confirmar un incremento, conserva el commit y, cuando Dirección
solicite una entrega de recuperación, genera una instantánea integrada
autocontenida en un único archivo `.tar.xz` con árbol de trabajo completo,
genealogía Git alcanzable, manifiesto y verificador de integridad. Incluye
la evidencia necesaria de continuidad; conserva separadas las genealogías
privadas. Verifica recuperación independiente y bytes desde Library.
El formato anterior de checkpoints delta se conserva únicamente como
antecedente; no generes deltas adicionales para la entrega única solicitada.

Sólo si el repositorio principal falta, recupera la última instantánea o checkpoint
verificado desde Library. Si existe pero presenta daños o divergencias,
conserva su estado antes de restaurar en un destino separado; no sobrescribas
trabajo no confirmado. No se requiere una cadena de bundles externos para
restaurar los nuevos checkpoints. La recuperación conserva la revisión de
trabajo; no concede promoción institucional ni publicación remota. Las
instantáneas y checkpoints anteriores se conservan como respaldo histórico.
