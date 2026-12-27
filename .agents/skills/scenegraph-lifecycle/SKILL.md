---
name: scenegraph-lifecycle
description: Reproduce retiro, sustitución y propiedad de nodos, tareas u observadores SceneGraph; úsala para avisos tardíos, temporizadores y cambios de fuente.
---

# Ciclo de vida SceneGraph

1. Identifica el productor, dueño del callback y estado que puede
   cambiar. Separa la selección lógica del nodo o tarea que la atiende.
2. Prueba el aviso actual y el tardío con el mismo dato; incluye rechazo
   de montaje/observación cuando aplique. Revoca al dueño antes de
   desprender o detener; no publiques un nodo cuya instalación falló.
3. El contexto de `roSGNodeEvent.GetInfo()` retrata campos al cambiar,
   no al entregar: no identifica a un productor anterior que escribe
   después del cambio en el mismo nodo. No lo acredites como resuelto.
4. En un reemplazo comprueba índice, geometría, foco del componente,
   número de órdenes `play` y restauración si falla. Si sólo cancelas
   una Task o Timer, exige que un sucesor no pierda su dueño.
5. Ejecuta los callbacks reales con [TDD](../test-driven-development/SKILL.md)
   y declara qué orden simulaste. La referencia SceneGraph y SGDEX
   orientan el diseño, no la cualificación física de XPR.
