Cualificación de identidad del recibo X02
=========================================

Assignment XPR-W03-A0001. Padre worker-03-inc-0014. La disposición
complementaria de Dirección recibida en el chat permite utilizar los
mecanismos legítimos del ambiente para recuperar, inspeccionar, almacenar
y persistir. No modifica el Ownership ni las autorizaciones de integración
o promoción. No se exige un nuevo permiso general de custodia. Se mantienen
las restricciones específicas de operación y las adjudicaciones pendientes.

BLD-02: instantánea del inventario
----------------------------------

Hipótesis: el recibo puede asociar un resultado positivo a bytes diferentes
de los interpretados. Se usó exclusivamente un archivo sintético y una copia
privada de la propuesta de inc-0014, identificada por SHA-256. Un doble de
verify cambia el inventario después de verificar el archivo. La observación
reproducible registra salida 0, verified=1 y digest del inventario cambiado.
El caso de eliminación produce FileNotFoundError en la propuesta anterior.
RED: 1 PASS, 1 FAIL, 1 ERROR. GREEN: 3 PASS. El nuevo parche vincula la
huella a la instantánea interpretada y rechaza cambios o ausencia observados
antes de emitir el recibo. No demuestra prevención general de TOCTOU, no
revierte efectos previos ni protege de cambios posteriores a la comprobación.
No se ejecutó acquire ni se modificó el receptor activo.

BLD-02: compatibilidad explícita
-------------------------------

El adaptador experimental migra únicamente un fixture histórico con digest
esperado explícito. Deriva count y lots a partir de pertenencia completa,
rechaza esquemas mixtos, duplicados y entradas huérfanas. Siete pruebas PASS,
incluida selección por el candidato estricto. No incorpora fallback al
receptor ni concede autoridad. El digest esperado debe fijarse por una
fuente independiente autorizada; los datos de ensayo son sintéticos. No
constituye una migración institucional ni resuelve la adjudicación pendiente.

Alcance
-------

BLD-01 conserva los resultados parciales; no hay nuevo esquema autorizado.
BLD-03 conserva 250/287 recepciones históricas, 37 originales y seis avisos
pendientes. BLD-04 conserva la cualificación parcial; no hubo nuevos renders
ni builds Sphinx. No se repitieron adquisiciones o recuperaciones generales.
Q01--Q03 parciales; X01 deshabilitada, X02 abierta P0, X03 abierta y
W03-C5-04 abierta. Sin cambio de BLD07, activación, instalación, redistribución,
construcción de distribución, OTA, N4 integral, N5 o promoción canónica.
