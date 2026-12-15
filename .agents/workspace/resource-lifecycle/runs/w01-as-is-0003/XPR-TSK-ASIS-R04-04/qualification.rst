Identidad visible, PTS y temporal simulado
==========================================

**Alcance:** MODEL_ORACLE_ONLY; no ejecución de fuentes productivas.

El mapa visible de cabeceras distingue ETag igual, contradictorio, ausente y débil. Dos entidades de igual total sin ETag superan la comparación visible sin ser iguales. Dos secuencias de PTS con extremos iguales estiman 93 s, pero una tiene retroceso intermedio. El temporal permanece tras cancelación y tras borrado simulado fallido. Los controles negativos de extremos y borrado son rechazados.

SEM-02/SEM-05: requiere validadores reales, continuidad temporal y comprobación independiente del recurso; 93 s histórico no es duración exacta.

Resultados
----------

- ``etag_conflict``: PASS_MODEL. Contradicciones visibles se rechazan; ausencia o debilidad no son testigo fuerte.
- ``same_total_different_entity``: PASS_MODEL. Total igual y ETag ausente no acreditan misma entidad.
- ``same_pts_endpoints``: PASS_MODEL. Extremos idénticos permiten estimaciones iguales con discontinuidad intermedia.
- ``cancel_without_delete``: PASS_MODEL. Cancelar no elimina el recurso.
- ``delete_failure``: PASS_MODEL. Borrado fallido no acredita ausencia.
- ``NEG_pts_endpoints``: NEGATIVE_REJECTED. Extremos positivos no acreditan continuidad.
- ``NEG_delete_attempt``: NEGATIVE_REJECTED. Intento de borrado fallido no acredita ausencia.

Los controles negativos preservan el valor esperado, observado y la discrepancia.
No se declara aceptación ni conformidad del producto.
