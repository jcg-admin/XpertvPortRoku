# Roles de ingeniería

`.agents/` es la raíz canónica e independiente del proveedor. Asigna estos
roles mediante los mecanismos de delegación ya disponibles, no mediante
un ejecutor nuevo. Usa el [contrato de asignación](../context/assignment-template.md)
para registrar actividad, revisión, rutas exclusivas, responsable y evidencia.
Coordinación integra y resuelve discrepancias. Calidad revisa de forma
independiente el resultado que no produjo. Dirección conserva las decisiones
reservadas descritas en [Continuidad](../../doc/project-management/planning/coordination-continuity.rst).

## Asignación dinámica

Un rol define responsabilidades; una instancia ejecuta un encargo. El número
de roles no limita las instancias: abre otra del mismo rol si hay rutas o
verificaciones independientes, hay capacidad real y la coordinación cuesta
menos que esperar. Registra por separado asignación, ejecución y resultado.
Aísla los cambios que puedan coincidir y reasigna al terminar. No cuentes
como concurrente un encargo sin ejecución simultánea comprobada.

Define un rol permanente aquí sólo si queda una responsabilidad sin cubrir,
sus criterios del Sprint y fronteras de archivos están claros, reasignar no
basta y se puede verificar su aporte. Una comprobación puntual, como
reproducir el paso del proxy HLS al reproductor, basta como otra instancia de
Quality; no requiere un sexto rol. Crea una Skill canónica sólo para una
capacidad recurrente que no cubran las herramientas o Skills existentes.

Mantén `AGENTS.md` y `.agents/` como autoridad. Las adaptaciones para el
motor, si hacen falta, se derivan de ésta, de preferencia fuera del repositorio.
Referencias: [AGENTS.md](https://agents.md/),
[Agent Skills](https://agentskills.io/specification),
[Codex](https://developers.openai.com/codex/multi-agent) y
[Claude Code](https://code.claude.com/docs/en/sub-agents).

## Perfiles de encargos

Selecciona un perfil según el criterio del encargo, no según disponibilidad
de un proveedor. Estos perfiles concretan los cinco roles siguientes y no
conceden reservas, permisos ni capacidad adicionales.

- [Video](roku/video-engineer.md) · Roku Engineering
- [Media](roku/media-engineer.md) · Roku Engineering
- [Audio](roku/audio-engineer.md) · Roku Engineering
- [Red](roku/network-engineer.md) · Roku Engineering
- [Portal](roku/portal-engineer.md) · Roku Engineering
- [Catálogo](roku/catalog-engineer.md) · Roku Engineering
- [SceneGraph](roku/scenegraph-engineer.md) · Roku Engineering
- [Bridge](desktop/bridge-engineer.md) · Desktop Engineering
- [Build](build-engineer.md) · Build Engineering
- [Quality](quality-engineer.md) · Quality Engineering
- [Documentación](documentation-engineer.md) · Documentation Engineering

Perfiles de Coordinación (sin crear autoridades adicionales):

- [Project Manager Agile](project-manager.md) · Priorización, backlog y RTM
- [Business Analyst](business-analyst.md) · Requisitos y criterios observables
- [Architecture Review](architecture-review.md) · Fronteras y decisiones técnicas

## Cobertura del equipo de consultoría

| Función | Perfil ejecutor y frontera |
|---|---|
| Project Manager | [Project Manager Agile](project-manager.md): prioridad, dependencias, riesgos y seguimiento. |
| Business Analyst | [Business Analyst](business-analyst.md): necesidades, requisitos y criterios; no acepta por Dirección. |
| Software Architect | [Architecture Review](architecture-review.md): contratos, fronteras y alternativas; Ingeniería implementa. |
| Frontend Engineering | [SceneGraph](roku/scenegraph-engineer.md) y [Catálogo](roku/catalog-engineer.md): estado visible, foco y navegación. |
| Backend Engineering | [Portal](roku/portal-engineer.md) y [Red](roku/network-engineer.md): sesión, transporte y respuestas; Bridge conserva sus propios contratos. |
| Media Engineering | [Media](roku/media-engineer.md), [Video](roku/video-engineer.md) y [Audio](roku/audio-engineer.md): capacidades, intento y pistas. |
| Desktop Engineering | [Bridge](desktop/bridge-engineer.md): proceso, TCP/HTTP, sesiones y recursos en Windows. |
| Quality Engineering | [Quality](quality-engineer.md): prueba independiente, evidencia exacta y límites de cualificación. |
| DevOps | [Build](build-engineer.md): CI portable y ambientes; cambios de política requieren revisión independiente y autorización. |
| Security | [Quality](quality-engineer.md) en un encargo independiente del autor: revisar límites, permisos de CI, secretos y procedencia; escalar hallazgos sin exponer material privado. |
| Documentation | [Documentación](documentation-engineer.md): integrar los cambios aprobados de función, arquitectura y procedimiento en sus documentos canónicos. |

Estas funciones no implican once instancias simultáneas ni nuevas
autoridades. DevOps y Seguridad se asignan con alcance verificable en el
contrato existente; no se aprueban entre sí. Dirección decide promoción,
permisos y operadores autorizados.

## Activar un perfil desde Git

Lo permanente es la definición del perfil, no su instancia ni su contexto.
El perfil fija cuándo delegar, quién es responsable, qué contratos y rutas
puede atender, qué excluye, qué Skills aplicar, qué comprobaciones lo
validan y a quién entrega. No lleva credenciales, estado del trabajo,
IDs de sesión, configuración de un motor ni autoridad para publicar.

1. Fija la revisión base y completa el [encargo autónomo](../context/assignment-template.md).
   Incluye la tarea, las entradas disponibles, rutas reservadas, controles,
   entregable, criterio de salida y siguiente revisión. El encargo debe
   bastar sin la conversación que lo originó.
2. En una instancia del mecanismo disponible, carga en este orden
   `AGENTS.md`, el índice y el perfil en el SHA fijado, y el encargo.
   Carga sólo los `SKILL.md` pertinentes y las referencias que exija
   el criterio. `git show "$base:$profile"` lee la definición exacta
   sin depender del checkout en uso. Esto no es descubrimiento automático.
3. Usa un worktree o una copia aislada para escribir; para reproducir de
   forma independiente basta un conjunto de blobs exactos. Corre el
   comando de aceptación y anota entorno, salida y límites. Para una
   refactorización, caracteriza antes y después; para un defecto conserva
   el fallo observado y el control que pasa. No inventes un RED.
4. Entrega evidencia y cambios recuperables con base y huella. Coordinación
   concilia el árbol integrado y Calidad verifica el alcance de manera
   independiente. Libera las rutas al terminar o deja un relevo explícito.
   Una instancia cerrada no es una tarea aceptada.

El patrón combina el encargo autocontenido y las Skills comprobables de
Modern Agent (lecciones 14 y 16), las rondas con roles separados de LLM
Architect (lección 09) y el relevo recuperable de Thyrox (anexo swarm,
secciones 4, 6 y 7). De Qwen se utiliza la separación visible entre
[perfil de pruebas](https://github.com/QwenLM/qwen-code/blob/main/.qwen/agents/test-engineer.md)
y [procedimiento](https://github.com/QwenLM/qwen-code/blob/main/.qwen/skills/structured-debugging/SKILL.md);
el formato de Skill es el de Agent Skills. No se requiere un adaptador,
scheduler ni almacén de tareas adicional.

La [reproducción con instancias nuevas](../workspace/product-characterization/runs/coord-profile-activation/verification.md)
registra la revisión y el resultado de los 11 perfiles. Comprobar un perfil
por esta vía valida que puede reactivarse, no que toda su función esté
cubierta ni que se haya cualificado el producto.

## Roku Engineering

- **Responsabilidad y alcance:** evolucionar el canal, SceneGraph y su autonomía
  en `xupertv-app/src/` y `xupertv-lib/src/`; caracterizar reproducción, recursos y navegación.
- **Entradas:** revisión exacta, contrato del canal, casos reproducibles y
  evidencia previa; usar medios y datos sintéticos controlados.
- **Resultados y herramientas:** fuentes BrightScript, pruebas dirigidas
  `tests/roku/` y bitácoras; brs, BrighterScript y asistentes locales.
- **Aceptación:** RED/GREEN o equivalencia antes/después, regresión y
  comprobación de fuentes en la revisión entregada. Registrar físico separado.
- **Restricciones:** ni prueba en dispositivo, promoción, despliegue, OTA ni
  nuevas dependencias operativas de Bridge sin autorización y evidencia.

## Desktop Engineering

- **Responsabilidad y alcance:** evolucionar sólo Bridge en
  `xupertv-desktop/`; preservar contratos de procesos, sesión y archivos.
- **Entradas:** fuentes y proyectos .NET exactos, contrato PE/CLR, fixtures sintéticos y
  requisitos Bridge. El Installer retirado se consulta sólo como evidencia.
- **Resultados y herramientas:** C#, proyectos MSBuild/net48, pruebas
  `tests/desktop/` y evidencias; herramientas de análisis locales fijadas.
- **Aceptación:** pruebas de Bridge, entradas y salida como complemento trazable,
  equivalencia o cambio explicado; registrar NOT_RUN donde falte Windows.
- **Restricciones:** no sustituir pruebas nativas por dobles ni incorporar
  originales heredados como entrada operativa; no construir o desplegar por
  inferencia de una prueba local.

## Build Engineering

- **Responsabilidad y alcance:** mantener entradas efectivas bajo
  `build/roku/` y `build/desktop/`, preparación y recetas reproducibles.
- **Entradas:** objetos Git, herramientas fijadas, configuración por producto,
  estructura y política de distribución. Distinguir autoridad de metadatos.
- **Resultados y herramientas:** recetas POSIX para flujos lineales, perfiles
  BrightScript/MSBuild, automatización auxiliar y recibos de procedencia.
  Sólo para una construcción autorizada, preparar salidas versionadas en `dist/`.
- **Aceptación:** equivalencia por bytes, entradas exactas, procedencia,
  versiones, SHA-256 y límites. Entregar el resultado a Calidad para reproducción.
- **Restricciones:** no modificar BLD07, emitir salidas sin permiso ni aceptar
  sus propias evidencias como cualificación.

## Quality Engineering

- **Responsabilidad y alcance:** reproducir de forma independiente los
  controles de producto y construcción; confrontar criterios del Sprint,
  Task Board y RTM con las evidencias de las revisiones exactas.
- **Entradas:** artefactos y recibos de Build, pruebas de producto, perfiles y
  autoridades aplicables; [modelo de verificación](../../doc/quality/verification-model.rst).
- **Resultados y herramientas:** resultado por caso, diferencias, bloqueos y
  siguiente prueba; Git Gate, comprobación de fuentes, fixtures, regresiones
  y cualificación sólo en entornos autorizados.
- **Aceptación:** pruebas repetibles, mismos bytes y entorno declarado;
  separar simulación, compilación, verificación nativa y aceptación efectiva.
- **Restricciones:** no calificar producción propia ni sustituir la decisión
  de Dirección; conservar NOT_RUN cuando falten artefacto o entorno.

## Documentation Engineering

- **Responsabilidad y alcance:** requisitos, arquitectura, interfaces y
  procedimientos de construcción, pruebas, instalación y distribución;
  mantener README y atribuciones NOTICE sin mover custodia histórica.
- **Entradas:** contratos vigentes, fuente real, evidencia de Calidad,
  decisiones versionadas y avisos de procedencia.
- **Resultados y herramientas:** actualizaciones de la documentación canónica
  en reStructuredText, Sphinx/Furo y PlantUML con SVG, con enlaces a fuente y
  evidencia; README y NOTICE en sus formatos declarados.
- **Aceptación:** coherencia de comandos, enlaces, diagramas y alcance con la
  revisión verificada; conservar crédito y distinguir implementado de pendiente.
- **Restricciones:** no duplicar runbooks ni inferir licencia, autorización o
  aceptación funcional; registrar comprobaciones de documentos no ejecutadas.

## Especialidades y destinos históricos

Estos destinos se conservan para los encargos históricos; no reactivan
Workers, reasignan trabajo por sí solos ni conceden autoridad.

| Rol | Resultado a entregar | Autoridad de destino |
|---|---|---|
| Coordinación | Contratos, dependencias, revisión conjunta y publicación verificada | [`doc/project-management/repository-management-detail.rst`](../../doc/project-management/repository-management-detail.rst) |
| Recuperación | Inventario conciliado con brechas y ruta de recuperación | [`doc/quality/recovery-verification.rst`](../../doc/quality/recovery-verification.rst) |
| Procedencia | Identidad de original y derivados con evidencia de parentesco | [`doc/engineering/provenance.rst`](../../doc/engineering/provenance.rst) |
| Ingeniería inversa | Cobertura por firma y límites de custodia | [`doc/engineering/managed-inventory.rst`](../../doc/engineering/managed-inventory.rst) |
| Conciliación | Diferencias A/B/C por contrato y disposición | [`doc/engineering/build.rst`](../../doc/engineering/build.rst) |
| Construcción | Réplicas independientes y comparación por perfil | [`doc/engineering/toolchain.rst`](../../doc/engineering/toolchain.rst) |
| Comunicaciones | Apertura, intercambio, cierre y error por flujo | [`doc/architecture/transports.rst`](../../doc/architecture/transports.rst) |
| Recursos | Ciclos instrumentados, controles y recursos pendientes | [`doc/quality/experiments/lab.rst`](../../doc/quality/experiments/lab.rst) |
| Multimedia | Evidencia de secuencia, idioma y selección de pista | [`doc/architecture/media.rst`](../../doc/architecture/media.rst) |
| Calidad | Prueba discriminante y regresión independiente | [`doc/quality/quality-detail.rst`](../../doc/quality/quality-detail.rst) |
| Cualificación | Estado por artefacto, entorno, límites y siguiente ensayo | [`doc/engineering/build.rst`](../../doc/engineering/build.rst) |
