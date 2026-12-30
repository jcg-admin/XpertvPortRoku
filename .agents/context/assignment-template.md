# Contrato de asignación

Completar en la actividad o en el encargo. Citar [`doc/project-management/dashboard-detail.rst`](../../doc/project-management/dashboard-detail.rst) y la autoridad técnica aplicable. Explicar las omisiones pertinentes.

| Campo | Valor a completar |
|---|---|
| Actividad y asignación | Identidad semántica, objetivo y procedencia del encargo |
| Responsable | Dueño del resultado, responsable de implementación, verificador independiente y dependencias |
| Perfil y Skills | Rutas leídas en el SHA canónico y procedimiento realmente utilizado |
| Base | Repositorio, SHA de partida, dependencias satisfechas y hallazgos previos |
| Alcance | Responsabilidad, rutas exclusivas, propuestas externas y exclusiones justificadas |
| Entradas | Identidades, versiones, acceso, restricciones y dependencias |
| Destino | Autoridad documental, entregables, canal permitido y disposición prevista; staging no concede promoción |
| Aceptación | Condiciones observables, controles, comandos y entorno |
| Relevo | Base y punta completas, artefacto recuperable con huella, comprobación pendiente y responsable de liberar rutas |

## Contrato de resultado

- Identificar asignación, ejecución, revisión probada y evidencia por criterio.
- Informar archivos, tamaños, SHA-256, padres, localizadores y recuperación mediante referencias al manifiesto.
- Separar resultados observados, fallos, límites, hipótesis y propuestas de integración.
- Registrar también el control negativo: qué se rechazó, por qué se
  esperaba el rechazo y qué estado debía permanecer intacto. Si no se
  ejecutó, declarar NOT_RUN; no inferir un PASS.
- Si hay staging, registrar revisión, entorno, entradas, salida y destino,
  distinguiendo una prueba desechable de una promoción autorizada.
- Registrar dictamen de coordinación, autoridad de destino y revisión integrada cuando exista. Actualizar Frontera con la siguiente comprobación independiente.


## Despacho y recuperación incremental

Antes de agregar un mecanismo, buscar procedimientos, controles y evidencia en
`.agents/` y en el backlog vigente. Dentro de la prioridad del Sprint, despachar
la primera actividad con dependencias satisfechas y rutas libres. Las tareas
con escritura se aíslan en worktrees o copias de trabajo; las lecturas y las
reproducciones independientes no adquieren una reserva global.

Si una ejecución se interrumpe, distinguir pruebas pendientes, fallo e
integración verificada. Recuperar desde el último SHA y la evidencia que
existan, no desde una promesa de reactivación ni por el número de commits.
Si el trabajo vive sólo en la instancia, preservar el parche o bundle con
huella y revisión base antes de liberar sus rutas. Coordinación comprueba la
huella, concilia el parche con las rutas asignadas y vuelve a ejecutar el
control relevante en el árbol combinado. Sólo los resultados comprobados
actualizan los criterios de alcance y sus vínculos; no sustituir el libro.

El aislamiento y relevo retoman prácticas observadas en Thyrox y Modern
Agent. La distinción entre resultado y cobertura se conserva en la RTM
existente. No implica importar archivos, usar un scheduler adicional ni
adoptar el formato de un motor.
