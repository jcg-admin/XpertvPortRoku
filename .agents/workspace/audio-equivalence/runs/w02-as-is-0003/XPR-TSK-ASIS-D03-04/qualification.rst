Modelo de selección y argumento del encoder
===========================================

La fuente privada coincide con el baseline. DetectEncoder prueba QSV, NVENC y AMF, con retorno libx264. LaunchTranscode sólo contiene ramas explícitas QSV/NVENC; AMF produce el token libx264. El campo JSON en ping y sesión se llama encoder (encoderName y enc son variables C#). El modelo usa una fuente sintética y máximo dos intentos, no reproduce procesos, tiempo o hardware. D03-F01-SPIKE continúa PREPARED_NOT_AUTHORIZED_NOT_EXECUTED.

Control negativo: 7/9. Modelo: 9/9.

La evidencia está en ``synthetic-cases.json`` y los resultados de cada prueba en
``tests/red.json`` y ``tests/green.json``. Estado: awaiting_review.
