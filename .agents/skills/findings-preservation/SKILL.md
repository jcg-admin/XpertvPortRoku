---
name: findings-preservation
description: Preservar hallazgos por hito
---

# Preservar hallazgos por hito

Consulta [`doc/quality/quality-detail.rst`](../../../doc/quality/quality-detail.rst). Trabaja desde la raíz del repositorio.

## Entradas

Actividad, revisión, ejecución, artefacto, ruta, símbolo o localizador y mediciones.

## Procedimiento

1. Actualiza findings/ después de cada hito y antes de cambiar de estrategia, compactar contexto, reasignar, esperar, terminar o retirar medios experimentales.
2. Asigna una identidad al hallazgo. Registra la referencia precisa, descripción, evidencia recuperable e interpretación. Clasifica cada afirmación como hecho, hipótesis, inferencia o pendiente.
3. Indica restricciones, aplicabilidad, cobertura, disposición, autoridad y actividades relacionadas. Vincula el resultado al manifiesto y actualiza Frontera.

## Evidencia y resultado

Otro responsable puede reproducir la observación y distinguir lo descartado de lo que requiere prueba.

## Límites

Excluye conversaciones, razonamientos internos y material sin derechos de publicación. Una huella sola no recupera bytes.

## Cierre documental

Actualiza RST y PlantUML pertinentes, concilia backlog y registros,
verifica sus referencias e identidades y versiona. Distingue la revisión
AS-IS, los experimentos y las propuestas TO-BE. Declara comprobaciones
no ejecutadas; una comunicación en chat no sustituye evidencia ni
documentación. Esta regla no modifica Assignment, Ownership o autoridad
de aceptación.
