---
name: scenegraph-ui-development
description: Desarrolla menús, foco, estados de carga, navegación y errores en SceneGraph; úsala cuando se editen componentes o transiciones visibles.
---

# Desarrollo de interfaz SceneGraph

- Busca primero una vista o componente activo con la responsabilidad
  requerida. Extrae lógica de carga y transformación sólo si la
  presentación queda con entradas explícitas; no dupliques indicadores.
- Prueba inicio, foco previo, llamada vigente, cambio de sección,
  cancelación y restauración con teclado remoto simulado. Una respuesta
  tardía no debe tomar el foco; un fallo no borra datos válidos. Distingue
  espera, sin resultados y error recuperable.
- Verifica archivos XML, nombres PascalCase y URI con
  `python3 -B build/roku-only/verify_component_names.py xupertv-roku`.
  Usa [ciclo de vida](../scenegraph-lifecycle/SKILL.md) para observadores
  y [TDD](../test-driven-development/SKILL.md) para el cambio visible.
- Documenta foco y datos observados por separado: un índice de un doble
  no prueba renderizado, accesibilidad ni manejo remoto en Roku.
