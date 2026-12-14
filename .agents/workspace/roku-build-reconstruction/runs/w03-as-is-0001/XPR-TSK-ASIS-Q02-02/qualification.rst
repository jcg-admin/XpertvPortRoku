Brechas de construcción AS-IS
=============================

:Control: XPR-COORD-W03-ASIS-0001
:Tarea: XPR-TSK-ASIS-Q02-02
:Criterios: CC34
:Estado: evidencia candidata pendiente de revisión independiente.

Se contrastaron las 79 fuentes históricas con la rama privada y coord-0031. Las diferencias se registran individualmente por hash. Se distingue la revisión AS-IS declarada, cuyo objeto Git completo no está disponible, de los archivos recuperados por identidad desde coord-0031.

El constructor de ingeniería build/candidates.py recupera blobs de Git, modifica etiquetas únicamente en una copia de trabajo y genera ZIP y PE experimentales. publicar_ota.py/build_all conserva el empaquetado, los alias y los auxiliares Desktop. No se ejecutó ninguna ruta de construcción ni OTA.

El futuro producto ZIP-only es un objetivo fuera del AS-IS de esta oleada. Bridge, Installer y FFmpeg no se retiran ni rediseñan. Los perfiles y sus dependencias requieren disponibilidad y admisión; no se declara reproducibilidad actual.

Fuentes y trazabilidad
---------------------

La evidencia estructurada se conserva en ``evidence.json``; los impactos
en ``documentation-impact.json``; no se modificaron los documentos
compartidos. El manifiesto específico permite verificar cada producto.

Impedimentos
------------

* workspace_registration_requires_coordination
* exact_baseline_commit_not_recovered
* current_build_not_authorized_or_executed
