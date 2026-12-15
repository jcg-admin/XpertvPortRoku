Identidad de instancia y ventanas HLS
=====================================

**Alcance:** MODEL_ORACLE_ONLY; no ejecución de fuentes productivas.

24 parejas sintéticas de ventana y reloj iguales se mantienen indistinguibles sin testigo de procedencia y se distinguen con testigos hipotéticos distintos. Se varía orden, repetición, vacío, tiempo e identidad local. El clasificador por ventana y el umbral de 25 segundos rechazan incorrectamente al menos una historia. Las seis parejas históricas conservan cinco proyecciones iguales y una diferente; no se repite la suite.

SEM-01/SEM-02: falta vincular el testigo de procedencia a la respuesta nativa; no se afirma que exista en el protocolo.

Resultados
----------

- ``indistinguishable_pair``: PASS_MODEL. Ventana, reloj y Task no identifican instancia.
- ``provenance_discriminant``: PASS_MODEL. Un testigo hipotético distinto permite discriminar.
- ``missing_provenance``: PASS_MODEL. Un testigo unilateral es insuficiente.
- ``same_window_different_instance``: PASS_MODEL. Variar orden, duplicados, vacío, tiempo y Task preserva el contraejemplo.
- ``time_threshold_negative``: PASS_MODEL. La misma instancia puede seguir vigente a 25 s.
- ``NEG_time_only``: NEGATIVE_REJECTED. El umbral 25 s debe fallar ante la misma instancia.
- ``NEG_window_only``: NEGATIVE_REJECTED. Ventana idéntica no garantiza misma instancia.

Los controles negativos preservan el valor esperado, observado y la discrepancia.
No se declara aceptación ni conformidad del producto.
