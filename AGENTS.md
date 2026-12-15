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

## Persistencia local de Coordinación

El repositorio principal es `/mnt/data/XpertvPortRoku/`. Si existe y su estado
es íntegro, continúa allí: no lo sustituyas ni restaures en cada interacción.
Después de confirmar un incremento, conserva el commit y genera un checkpoint
`xpr-coord-NNNN-delta.tar.xz` autocontenido en
`/mnt/data/xpr-recovery/checkpoints/`. Incluye la genealogía Git alcanzable
completa, el manifiesto del incremento, las identidades de archivos y los
checksums. Verifica su recuperación independiente sin depender de otros deltas.
Persiste el checkpoint, su SHA-256 y el informe de verificación en
`Library/Roku/project-checkpoints/coord-NNNN/`. Recupera los originales
publicados y verifica sus bytes antes de considerar terminada la custodia.

Sólo si el repositorio principal falta, recupera el último checkpoint
verificado desde Library. Si existe pero presenta daños o divergencias,
conserva su estado antes de restaurar en un destino separado; no sobrescribas
trabajo no confirmado. No se requiere una cadena de bundles externos para
restaurar los nuevos checkpoints. La recuperación conserva la revisión de
trabajo; no concede promoción institucional ni publicación remota. Los
checkpoints anteriores se conservan como respaldo histórico.
