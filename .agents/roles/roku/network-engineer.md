# Red: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Timeout, cancelación o restablecimiento del transporte.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/VideoPlayer/vod/VodSourceProbe.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [network-recovery](../../skills/network-recovery/SKILL.md), [test-driven-development](../../skills/test-driven-development/SKILL.md).
- **Referencia/verificación:** [`doc/project-management/planning/requirements/roku-operational-autonomy.json`](../../../doc/project-management/planning/requirements/roku-operational-autonomy.json). Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Usar dobles o loopback autorizado; distinguir Portal y medios, resultado vigente y evento ajeno. No declarar acceso a Internet.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
