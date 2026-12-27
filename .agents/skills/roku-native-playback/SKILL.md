---
name: roku-native-playback
description: Verifica reproducción directa, selección y recuperación Live/VOD nativas en Roku; úsala al cambiar la decisión de reproducir, elegir variante o informar incompatibilidad.
---

# Reproducción nativa Roku

- Traza la ruta desde la variante hasta `ContentNode` y la orden
  `Video.control`. Mantén separadas compatibilidad confirmada,
  incompatibilidad y capacidad desconocida. Lee el SDK pertinente antes
  de interpretar el resultado de un dispositivo.
- Usa [análisis multimedia](../media-format-analysis/SKILL.md) para no
  deducir códecs o contenedores sólo por la extensión. Preserva los
  grupos declarados y delega el máster íntegro cuando falte contexto
  para elegir una variante.
- Elige primero las rutas nativas compatibles. La ausencia del Bridge
  no bloquea catálogo, selección o reproducción compatible. Distingue
  transporte agotado de incompatible, y no uses un complemento sin
  configuración y contrato aplicables.
- Verifica entrada válida, alternativa, agotamiento y caso con Bridge
  ausente mediante [TDD](../test-driven-development/SKILL.md). Para
  retirar una fuente o un Video, usa
  [ciclo de vida](../scenegraph-lifecycle/SKILL.md). El análisis local
  o el compilador no demuestran imagen, audio ni estado físico.
