Contadores de propiedad y finalización
======================================

**Alcance:** MODEL_ORACLE_ONLY; no ejecución de fuentes productivas.

El doble de cuatro recursos mantiene consumo, aceptación, publicación, entrega, STOP, cierre solicitado y cierre confirmado por separado. Envío parcial 564/188, publicación antes de rechazo y sucesor no cerrado bajo detención no acreditan entrega ni fuga. Se inyecta cierre fallido y se conserva la discrepancia entre solicitud y confirmación. Los dos controles negativos confunden aceptación o STOP con efectos confirmados.

SEM-05: la vida efectiva del sucesor, causalidad PMT, cierre real y entrega requieren sockets y SceneGraph; las secuencias de operaciones son entradas del modelo, no ejecución de RunTsProxy.

Resultados
----------

- ``partial_send``: PASS_MODEL. Consumo 564 y aceptación 188 no son entrega confirmada.
- ``retained_successor``: PASS_MODEL. STOP al retornar sucesor: cierre de A y listener sin cierre de B.
- ``stop_without_confirmation``: PASS_MODEL. Solicitud STOP no acredita finalización.
- ``pmt_before_reject``: PASS_MODEL. Publicación PMT previa al rechazo no acredita aceptación.
- ``close_failure``: PASS_MODEL. Cierre solicitado del origen no es cierre confirmado.
- ``NEG_accept_delivery``: NEGATIVE_REJECTED. Aceptación no equivale a entrega.
- ``NEG_stop_close``: NEGATIVE_REJECTED. STOP no equivale a cierre confirmado.

Los controles negativos preservan el valor esperado, observado y la discrepancia.
No se declara aceptación ni conformidad del producto.
