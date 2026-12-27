# Bridge: perfil de asignación

- **Rol:** Desktop Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Listener, petición, sesión, STOP o retiro de recursos.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-desktop/bridge/XuperTvBridge.cs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [bridge-session-verification](../../skills/bridge-session-verification/SKILL.md), [artifact-qualification](../../skills/artifact-qualification/SKILL.md).
- **Referencia/verificación:** `tests/desktop/README.rst`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Distinguir SID/época, cliente encolado y en curso, cierre fuera del lock y sucesor intacto. Separar portable, net48 y Windows.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
