# Media: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Manifiestos, rangos, ruta directa, formatos o fuentes.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/VideoPlayer/hls/ManifestProxy.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [roku-native-playback](../../skills/roku-native-playback/SKILL.md), [behavioral-characterization](../../skills/behavioral-characterization/SKILL.md).
- **Referencia/verificación:** `tests/roku/ManifestMixedGroupsTests.brs`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Probar ventana válida, manifiesto no proyectable y alternativa; separar formato, códec, transferencia y decodificación.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
