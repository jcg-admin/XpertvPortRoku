# Build: perfil de asignación

- **Rol:** Build Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Cambio de fuentes de receta, dependencias fijadas o recibos.
- **Contrato y rutas:** usa [la plantilla](../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `build/roku/prepare_sources.py`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [artifact-qualification](../skills/artifact-qualification/SKILL.md), [git-workflow](../skills/git-workflow/SKILL.md).
- **Referencia/verificación:** [`doc/engineering/build.rst`](../../doc/engineering/build.rst). Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Confirmar revisión exacta, fuentes y hashes, herramientas y exclusiones. No generar producto sin autorización de Dirección.
- **Límites comunes:** aplica el [índice](README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
