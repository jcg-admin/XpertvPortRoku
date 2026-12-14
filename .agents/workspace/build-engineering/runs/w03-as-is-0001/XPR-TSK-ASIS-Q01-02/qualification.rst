Staging y custodia: frontera efectiva
=====================================

:Control: XPR-COORD-W03-ASIS-0001
:Tarea: XPR-TSK-ASIS-Q01-02
:Criterios: CC34
:Estado: evidencia candidata pendiente de revisión independiente.

En la referencia activa, main de offline_provision crea verified_stage para la CLI; provision directa consume la ruta que recibe. check-only sólo comprueba la aprobación y el lote. Esta distinción no atribuye al código activo el propietario único experimental.

La propuesta inc-0019, con adjudicación semántica pendiente, reporta 127 ejecuciones y dos ciclos RED/GREEN. Se verificaron los registros finales, las identidades de los parches y seis métodos AST intactos; dos métodos cambiaron su instrumentación. No se reejecutaron pruebas acreditadas sin nueva hipótesis.

Las mediciones sintéticas de CLI pasan de dos copias a una para 64 KiB y 1 MiB; directa mantiene una y check-only cero. No son benchmark, RSS ni espacio físico. La limpieza de staging no revierte efectos ni elimina el destino parcial sin profile.json. No se localizó la definición original de CST01–07; se registra pendiente y no se inventa su correspondencia.

Fuentes y trazabilidad
---------------------

La evidencia estructurada se conserva en ``evidence.json``; los impactos
en ``documentation-impact.json``; no se modificaron los documentos
compartidos. El manifiesto específico permite verificar cada producto.

Impedimentos
------------

* workspace_registration_requires_coordination
* exact_baseline_commit_not_recovered
* CST01-CST07_definition_not_located
