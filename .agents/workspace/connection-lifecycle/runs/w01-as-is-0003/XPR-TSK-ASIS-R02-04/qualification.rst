Resultados, host y seek en un modelo aislado
============================================

**Alcance:** MODEL_ORACLE_ONLY; no ejecución de fuentes productivas.

La cola de eventos del modelo distingue propietario, nodo, generación, operación y efecto. STOP usa H1 capturado frente a H2 vigente, recurre a H2 cuando H1 está vacío y no solicita destino si ambos faltan. Retiro sin SID no solicita operación remota. El resultado positivo retenido tras el retiro no se admite. El playing ajeno inyectado consume seek 31 sobre el video actual del modelo. SID y HTTP 200 por sí solos no discriminan vigencia.

SEM-01/SEM-05: requiere scheduler nativo, procedencia de playing, destino remoto y confirmación efectiva; no se decide restauración de seek.

Resultados
----------

- ``captured_host``: PASS_MODEL. STOP usa host capturado aunque la configuración cambie.
- ``missing_host``: PASS_MODEL. Sin host capturado usa configuración, sin ambos no pide STOP.
- ``retire_without_sid``: PASS_MODEL. Retirar sin SID solicita STOP local, no remoto.
- ``late_result``: PASS_MODEL. Resultado positivo en cola después del retiro no admite efecto.
- ``foreign_playing``: PASS_MODEL. Playing ajeno inyectado consume seek del video actual; hipótesis acotada.
- ``missing_both_hosts``: PASS_MODEL. Sin destinos no hay solicitud remota pese al SID.
- ``NEG_sid_only``: NEGATIVE_REJECTED. SID idéntico no prueba propietario vigente.
- ``NEG_http_only``: NEGATIVE_REJECTED. HTTP 200 histórico no acredita vigencia.

Los controles negativos preservan el valor esperado, observado y la discrepancia.
No se declara aceptación ni conformidad del producto.
