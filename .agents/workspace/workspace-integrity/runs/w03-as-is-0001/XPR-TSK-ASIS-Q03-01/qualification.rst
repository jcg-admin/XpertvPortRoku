Regresión transversal y discrepancias
=====================================

:Control: XPR-COORD-W03-ASIS-0001
:Tarea: XPR-TSK-ASIS-Q03-01
:Criterios: CC08, CC19, CC34
:Estado: evidencia candidata pendiente de revisión independiente.

Se verificaron seis logs de Coordinación. Las dos discrepancias estáticas (inventario estructural y catálogo de transportes) y las dos fallas legacy se conservan. Los resultados de la migración anterior no se convierten en PASS.

La comprobación nueva en dos revisiones disponibles observó estructura y transportes satisfactorios en inc-0019, y ambos fallidos en coord-0031. No se atribuyen los resultados al commit AS-IS no recuperado. En cada revisión se analizaron 15 XML y 114 referencias literales pkg:/, además de las referencias del manifest, sin faltantes observados. No se prueban referencias dinámicas ni Roku físico.

Se preservó la evidencia histórica de aislamiento. No se reejecutó build/isolation.py porque compila artefactos. Los dos contratos legacy siguen fallidos en la evidencia de Coordinación; no se cambian oráculos.

Fuentes y trazabilidad
---------------------

La evidencia estructurada se conserva en ``evidence.json``; los impactos
en ``documentation-impact.json``; no se modificaron los documentos
compartidos. El manifiesto específico permite verificar cada producto.

Impedimentos
------------

* workspace_registration_requires_coordination
* exact_baseline_commit_not_recovered
* preexisting_four_discrepancies
* legacy_and_build_isolation_not_reexecuted
