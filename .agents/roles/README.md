# Roles de ingeniería

`.agents/` es la raíz canónica e independiente del proveedor. Asigna estos
roles mediante los mecanismos de delegación ya disponibles, no mediante
un ejecutor nuevo. Usa el [contrato de asignación](../context/assignment-template.md)
para registrar actividad, revisión, rutas exclusivas, responsable y evidencia.
Coordinación integra y resuelve discrepancias. Calidad revisa de forma
independiente el resultado que no produjo. Dirección conserva las decisiones
reservadas descritas en [Continuidad](../../doc/project-management/planning/coordination-continuity.rst).

## Roku Engineering

- **Responsabilidad y alcance:** evolucionar el canal, SceneGraph y su autonomía
  en `xupertv-roku/`; caracterizar reproducción, recursos y navegación.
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
| Coordinación | Contratos, dependencias, revisión conjunta y publicación verificada | doc/project-management/repository-management-detail.rst |
| Recuperación | Inventario conciliado con brechas y ruta de recuperación | doc/quality/recovery-verification.rst |
| Procedencia | Identidad de original y derivados con evidencia de parentesco | doc/engineering/provenance.rst |
| Ingeniería inversa | Cobertura por firma y límites de custodia | doc/engineering/managed-inventory.rst |
| Conciliación | Diferencias A/B/C por contrato y disposición | doc/engineering/build.rst |
| Construcción | Réplicas independientes y comparación por perfil | doc/engineering/toolchain.rst |
| Comunicaciones | Apertura, intercambio, cierre y error por flujo | doc/architecture/transports.rst |
| Recursos | Ciclos instrumentados, controles y recursos pendientes | doc/quality/experiments/lab.rst |
| Multimedia | Evidencia de secuencia, idioma y selección de pista | doc/architecture/media.rst |
| Calidad | Prueba discriminante y regresión independiente | doc/quality/quality-detail.rst |
| Cualificación | Estado por artefacto, entorno, límites y siguiente ensayo | doc/engineering/build.rst |
