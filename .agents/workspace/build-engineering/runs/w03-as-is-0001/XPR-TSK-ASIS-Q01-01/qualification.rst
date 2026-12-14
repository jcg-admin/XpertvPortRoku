Aprovisionamiento: identidad y autoridad
========================================

:Control: XPR-COORD-W03-ASIS-0001
:Tarea: XPR-TSK-ASIS-Q01-01
:Criterios: CC34
:Estado: evidencia candidata pendiente de revisión independiente.

Se conciliaron 287 entradas únicas, sus pertenencias inversas en ocho lotes y las 35 ruedas con el lock. Son identidades declaradas, no nuevas recepciones.

La revisión activa implementa selección, lectura sin enlaces, comprobación de hashes y recepción verified_bytes_only. La CLI valida el SHA-256 comunicado de la aprobación; check_lot exige aprobación de uso interno, licencia y referencia al aviso. La API directa recibe un dict y no acredita procedencia de autoridad.

Las cinco decisiones siguen independientes. No se ejecutó adquisición, instalación, activación o redistribución. X02 queda abierta P0; 250/287 históricas, 37 pendientes y seis avisos.

Fuentes y trazabilidad
---------------------

La evidencia estructurada se conserva en ``evidence.json``; los impactos
en ``documentation-impact.json``; no se modificaron los documentos
compartidos. El manifiesto específico permite verificar cada producto.

Impedimentos
------------

* workspace_registration_requires_coordination
* exact_baseline_commit_not_recovered
