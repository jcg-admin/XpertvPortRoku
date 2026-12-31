# Portal: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Renovación, entrega y orden de reintentos.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/MainScene/PortalRetrySchedule.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [network-recovery](../../skills/network-recovery/SKILL.md), [behavioral-characterization](../../skills/behavioral-characterization/SKILL.md).
- **Referencia/verificación:** `xupertv-lib/src/components/PortalService/PortalRequestTask.brs`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Conservar presupuesto, cancelación y contrato autorizado; no introducir acceso, destinos, cambios de autenticación o criptografía.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
