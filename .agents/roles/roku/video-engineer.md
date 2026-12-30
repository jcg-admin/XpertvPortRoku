# Video: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Cambio de fuente, retiro de renderer o callback atrasado.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/VideoPlayer/VideoPlayer.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [scenegraph-lifecycle](../../skills/scenegraph-lifecycle/SKILL.md), [roku-native-playback](../../skills/roku-native-playback/SKILL.md).
- **Referencia/verificación:** `tests/roku/native/engineering-references.md`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Conservar un único dueño y un solo play. Comparar emisor A/B y distinguir nodo reutilizado; preservar seek, geometría y overlays.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
