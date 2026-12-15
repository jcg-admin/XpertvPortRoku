Identidad de pista y preferencia en el modelo
=============================================

**Alcance:** MODEL_ORACLE_ONLY; no ejecución de fuentes productivas.

El doble diferencia inventario desconocido, retenido, vacío, no seleccionado y seleccionado. PID reutilizado por B, ordinal reordenado e idiomas iguales no acreditan identidad entre productores. La preferencia manual cambia sin selección confirmada y se conserva al retorno directo, que invalida inventario. El registro Desktop autenticado contiene seis salidas y seis PID distintos, dos con idioma spa; el modelo no observa audio audible.

SEM-03/SEM-04: requiere identidad causal de pista, señalización PMT y salida audible; no se recuperó medio ni se ejecutó FFmpeg o C#.

Resultados
----------

- ``unknown_vs_empty``: PASS_MODEL. Desconocido, retenido y vacío son estados diferentes.
- ``reused_pid``: PASS_MODEL. PID reutilizado por otro propietario no acredita identidad de pista.
- ``reordered_ordinal``: PASS_MODEL. Ordinal constante puede apuntar a PID diferente.
- ``repeated_language``: PASS_MODEL. Mismo idioma no implica misma selección.
- ``manual_preference``: PASS_MODEL. Preferencia manual no es selección confirmada; desaparición y reaparición.
- ``direct_return``: PASS_MODEL. Retorno directo invalida inventario conservando preferencia.
- ``historical_desktop_six``: PASS_MODEL. El registro histórico muestra seis salidas; no audio Roku.
- ``NEG_pid_ordinal_language``: NEGATIVE_REJECTED. PID, ordinal e idioma iguales no acreditan identidad entre propietarios.

Los controles negativos preservan el valor esperado, observado y la discrepancia.
No se declara aceptación ni conformidad del producto.
