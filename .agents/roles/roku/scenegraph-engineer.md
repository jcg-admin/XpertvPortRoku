# SceneGraph: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Foco, diálogo, retorno, overlay o composición de nodos.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/VideoPlayer/VideoPlayer.xml`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [scenegraph-lifecycle](../../skills/scenegraph-lifecycle/SKILL.md), [test-driven-development](../../skills/test-driven-development/SKILL.md).
- **Referencia/verificación:** `tests/roku/native/engineering-references.md`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Probar cierre y foco restaurado, retirar observadores y separar lógica del árbol. Cambiar XML compartido sólo con ruta reservada.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
