# Audio: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Selección, pistas TS o preferencia de idioma.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/VideoPlayer/audio/NativeAudioPreference.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [roku-native-playback](../../skills/roku-native-playback/SKILL.md), [test-driven-development](../../skills/test-driven-development/SKILL.md).
- **Referencia/verificación:** `build/roku-only/node/native_audio_region.green.log`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Preservar identidad y selección de pista vigente; aislar idioma explícito, lista incompleta y pistas tardías. No inferir audibilidad.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
