---
name: documentation-from-diff
description: Actualiza procedimientos, arquitectura y trazabilidad desde un diff Git verificado; úsala al documentar criterios, rutas, comandos o evidencias que cambiaron.
---

# Documentación basada en Git

- Delimita el padre y la revisión probada. Lee primero
  `git diff --name-status BASE..HEAD`, el cambio productivo y su control;
  no infieras funciones terminadas del asunto del commit.
- Busca la autoridad existente: perfil técnico, runbook, arquitectura,
  RTM o backlog. Conserva un dato en su fuente y enlázalo donde haga
  falta. Verifica consumidores de rutas renombradas y pasos del comando.
- Cambia sólo los criterios que el control demuestra. Distingue revisión
  entregada, publicada, prueba con dobles, ejecución portable y
  cualificación nativa. Si falta evidencia, conserva el residual.
- Valida rutas relativas, JSON afectado y Git Gate. No toques el libro
  operativo ni cabeceras para aparentar avance. Reporta qué no cambió
  y quién recibe la próxima comprobación.
