Integridad de evidencia y evolución de autoridades
==================================================

XPR-W03-BUILD-0018-01, propuesta BLD07 sobre coord-0018. Los registros
históricos no se sustituyen por las versiones activas. Para las ocho
discrepancias adjudicadas se verifica el registro completo, la revisión
ancestral, el blob Git, su tamaño y SHA-256. Dos revisiones declaradas
requieren las correcciones efectivas preservadas por Coordinación.
La política ``research/workspace-evolution.json`` fija cada identidad
activa autorizada; el archivo de trabajo debe coincidir con HEAD y con
esa identidad. Agregar una evolución exige una nueva adjudicación.

El manifiesto de desktop-build-resource carecía de diez campos y de la
sección Frontera. Se propone completarlos sin sustituir sus siete
registros; la novena autorización de evolución corresponde al README.
Los registros legados no evolucionados conservan su comprobación de
bytes y la comparación íntegra contra la base coord-0018: su campo
revision no siempre identifica el commit que introdujo el archivo.
No se atribuye recuperación de ese blob a una revisión incorrecta.
Los registros agregados sí deben recuperar sus bytes de revision:path.

Ejecutar, después de adjudicar e incorporar las postimágenes::

   python -B research/workspace.py --baseline REVISION_ANTERIOR \
       --evolution-sha256 SHA256_ADJUDICADO_INDEPENDIENTEMENTE

La huella de la política se comunica por separado y no se autoautoriza
calculándola desde una copia no verificada. Una modificación posterior de
una autoridad exige su propia identidad activa adjudicada; HEAD por sí
solo no basta. Registrar productos después del commit real mediante el
registrador de Worker-03, preservando los registros de Coordinación.
No copiar el manifiesto experimental. BLD07 es independiente de X02.
