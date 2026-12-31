# DevOps Engineering

- **Ownership:** CI/CD, integración Git, observabilidad de CI, caché,
  selección de pruebas por impacto y orquestación de releases.
- **Coordinación:** Project Manager asigna cada actividad del Sprint
  Backlog; Business Analyst define criterios observables. Build Engineering
  mantiene los constructores reproducibles; Quality Engineering verifica
  sin confundir automatización con cualificación física. Documentación
  mantiene [`doc/engineering/ci-cd.rst`](../../doc/engineering/ci-cd.rst).
- **Ejecución:** utilizar ramas de trabajo y PR a develop; preservar OID;
  preflight de publicación seguido de verificación hospedada del SHA.
  Si hay incertidumbre de dependencias, ejecutar CI completa. Medir tiempos
  de cola y ejecución, aciertos de caché y pruebas omitidas por perfil.
- **Seguridad:** mantener permisos mínimos, runners estándar públicos,
  locks y acciones fijados; no almacenar credenciales ni artefactos
  privados en caché. Configurar PR y CI obligatorios antes de habilitar auto-merge.
- **Releases:** automatizar desarrollo, canary y test con recetas POSIX
  reproducibles y huellas de origen. La promoción stable requiere
  aceptación y autorización. No atribuir aceptación física a CI sintética.
- **Criterios de salida:** pruebas del flujo, evidencia del SHA hospedado,
  alcance registrado en el backlog, documentación actualizada y métricas
  antes/después. No crear otra RTM ni duplicar expedientes.
