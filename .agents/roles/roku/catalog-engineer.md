# Catálogo: perfil de asignación

- **Rol:** Roku Engineering. Instancia temporal; no constituye un rol adicional.
- **Activación:** Paginación, búsqueda, filtros, caché o filas.
- **Contrato y rutas:** usa [la plantilla](../../context/assignment-template.md).
  Anota revisión, responsable, pruebas y rutas exclusivas. Punto de partida:
  `xupertv-lib/src/components/HomeScreen/HomeScreen.brs`; no reserva por sí solo ese archivo ni sus consumidores.
- **Procedimientos:** [test-driven-development](../../skills/test-driven-development/SKILL.md), [behavioral-characterization](../../skills/behavioral-characterization/SKILL.md).
- **Referencia/verificación:** `tests/roku/GridDirectionTests.brs`. Identifica los casos dirigidos y
  registra revisión, entorno, comando, resultado y límites.
- **Criterio de entrega:** Probar dueño vigente, página parcial, vacío explícito, reintento y preservación de filas/filtros; no acreditar navegación física.
- **Límites comunes:** aplica el [índice](../README.md).
  No reescribir historia publicada, publicar, desplegar, ejecutar OTA ni
  modificar BLD07; entregar evidencia o impedimento y liberar rutas.
