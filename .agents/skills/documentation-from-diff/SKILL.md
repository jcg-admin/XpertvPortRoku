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

- En documentos activos, enlaza archivos de doc/ desde la carpeta del
  documento consumidor (Markdown o RST; :doc: y :ref: de Sphinx cuando
  correspondan). Conserva los enlaces válidos y las citas históricas con
  su ancla. No conviertas comandos, manifiestos ni ejemplos literales.
  Si un destino no existe en el árbol y no hay traslado comprobado,
  conserva el localizador histórico como texto indicando su ausencia,
  o retira sólo navegación obsoleta que no pierda significado.
  No inventes archivos sucesores ni reconstruyas todo el historial.
- Comprueba cada destino nuevo o modificado contra el árbol versionado;
  si usa fragmentos, comprueba también la sección correspondiente.
  Un destino faltante bloquea únicamente la obligación activa que lo
  necesita, no todo el desarrollo.

La auditoría existente se ejecuta desde la raíz sobre el checkout
versionado exacto:

```sh
python -B .agents/tools/coord_document_audit.py . /tmp/document-audit.json
python -B tests/ci/test_document_reference_links.py
```

Distingue `unresolved_literal_references` (directivas y :doc:) de
`explicit_document_link_findings` (enlaces locales Markdown/RST).
El segundo control resuelve archivos y anclas explícitas; una ancla
implícita requiere comprobar la salida de Sphinx o el render Markdown.
No es un nuevo Gate general ni acredita por sí solo navegación renderizada.
