Integridad de evidencia y evolución de autoridades
==================================================

XPR-W03-BUILD-0018-01, propuesta BLD07 sobre coord-0018. Los registros
históricos no se sustituyen por las versiones activas. Para las ocho
discrepancias adjudicadas se verifica el registro completo, la revisión
ancestral, el blob Git, su tamaño y SHA-256. Dos revisiones declaradas
requieren las correcciones efectivas preservadas por Coordinación.
La política ``.agents/context/workspace-evolution.json`` fija cada identidad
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

   python -B .agents/tools/workspace.py --baseline REVISION_ANTERIOR \
       --evolution-sha256 SHA256_ADJUDICADO_INDEPENDIENTEMENTE

La huella de la política se comunica por separado y no se autoautoriza
calculándola desde una copia no verificada. Una modificación posterior de
una autoridad exige su propia identidad activa adjudicada; HEAD por sí
solo no basta. Registrar productos después del commit real mediante el
registrador de Worker-03, preservando los registros de Coordinación.
No copiar el manifiesto experimental. BLD07 es independiente de X02.

Conciliación coord-0021
-----------------------

Se reproduce el candidato modular sobre coord-0018: 68 contratos y
12 actividades con 223 registros. La base vigente de preservación es
coord-0020: 12 actividades y 279 registros. La migración Desktop agrega
los diez campos faltantes y Frontera sin sustituir sus 33 registros.
Se distinguen versiones de la misma ruta por revisión e identidad, no
se admiten identificadores repetidos ni una versión duplicada.
Se localizaron 102 registros adicionales cuya revisión declarada no
contiene el objeto exacto; sus bytes sí son recuperables de commits
ancestrales. La política conserva el registro original y vincula una
revisión de almacenamiento comprobada, no una atribución de origen.
Los registros ordinarios verifican también los bytes históricos.
La autorización externa del SHA-256 de la política sigue siendo
obligatoria. El arnés NativeListenerProbe.cs fue revisado estáticamente
para su identidad exacta; no fue compilado ni ejecutado.
Los cambios posteriores de rutas activas requieren nueva adjudicación.
La transición AP propuesta sobre la huella anterior queda obsoleta.

Continuidad coord-0022
----------------------

Las autoridades evolucionadas de W01 y W02 fueron verificadas contra
sus preimágenes, y conciliadas con la revisión vigente. Se conservan
los registros históricos y sus revisiones efectivas de almacenamiento.
El digest externo actualizado se entrega en policy-authority.json;
la base de preservación no se modifica. No se aplica la transición AP
anterior. La verificación local no acredita custodia externa.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

La custodia privada no equivale a publicación institucional. Los dos puntos de instrumentación y seis métodos AST intactos deben permanecer trazables, sin alterar oráculos.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
