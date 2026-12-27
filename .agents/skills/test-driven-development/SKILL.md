---
name: test-driven-development
description: Corrige defectos o incorpora comportamiento verificable con RED/GREEN y regresiones; úsala para depurar fallos de Roku o Bridge antes de editar fuentes productivas.
---

# Desarrollo dirigido por pruebas

1. Fija el SHA, entrada, estado esperado y un síntoma observable. Busca
   el arnés que invoca la función productiva; un conteo o un grep no
   reemplazan la condición de comportamiento.
2. Si la causa no está clara, formula hipótesis excluyentes. Instrumenta
   sólo la frontera que las distingue (identidad, orden, resultado o
   recursos). Revisa la bitácora de esa ejecución antes de seguir.
3. Ejecuta el caso nuevo contra la fuente sin corregir. Admite RED sólo
   por la aserción prevista, no por entradas ausentes o error del arnés.
   Conserva un caso vecino ya conforme. Registra RED en Git.
4. Aplica el cambio mínimo para pasar el caso, repite la regresión local
   dirigida y registra GREEN. Si limpias el diseño, repite las mismas
   pruebas después del refactor.
5. Para mover código sin cambiar comportamiento, usa
   [caracterización](../behavioral-characterization/SKILL.md) antes y
   después; no fabriques un RED. La entrega sigue
   [Git Workflow](../git-workflow/SKILL.md).

Identifica si el control usa dobles, integración local o un entorno
nativo autorizado. Nunca traslades aceptación entre esas poblaciones.
