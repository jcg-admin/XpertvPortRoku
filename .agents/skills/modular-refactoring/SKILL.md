---
name: modular-refactoring
description: Extrae responsabilidades de módulos Roku o Bridge cuando los tests permitan preservar contratos; úsala para simplificar acoplamiento, no para un renombre cosmético.
---

# Refactorización modular

- Elige una frontera que se pueda verificar: quien adquiere el recurso,
  quien decide la política y quien presenta el resultado. Si extraer no
  elimina una responsabilidad del consumidor ni acorta su contrato,
  conserva la implementación y explica por qué.
- Identifica llamadas, callbacks XML, referencias de compilación y
  contratos externos en el árbol Git. Caracteriza el comportamiento con
  la [Skill existente](../behavioral-characterization/SKILL.md).
- Mueve una responsabilidad; preserva el orden de los efectos y el
  propietario del estado. Evita adaptadores sin consumidores, servicios
  nuevos y dependencias de plataforma innecesarias.
- Repite controles dirigidos, compilación de fuentes y regresiones
  cercanas. Deja en el backlog lo que sigue acoplado; no cierres un
  objetivo por contar archivos nuevos. Si cambias el comportamiento,
  separa el ciclo de [TDD](../test-driven-development/SKILL.md).
