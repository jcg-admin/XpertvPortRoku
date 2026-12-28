Pérdida de continuidad y nueva reproducción D05
================================================

No se localizaron los objetos Git fefc76ac7eea3584e320867f5fbe256ffc7b2dd7
y 13aae673e58e478e7b4d98e19ac7b72e5c5384dc en los cuatro repositorios
accesibles, en la carpeta de checkpoints de Library ni en la consulta
dirigida a jcg-admin/XpertvPortRoku (422, objeto no encontrado).
No se acredita pérdida universal; la genealogía original queda no
recuperable por los medios disponibles. No se reconstruyen ni se
reasignan los SHA originales.

La nueva ejecución parte de 4f1c17ef00694fa6bb297e13ad8e5422729d5324,
descendiente verificable de la instantánea 0002. El RED nuevo reproduce
el reemplazo eliminado (70 PASS y un FAIL); el GREEN nuevo ejecuta 75
aserciones sin fallo. El diario se registra con el archivo abierto
antes de escribir el ZIP. El adaptador Windows prueba la identidad
en el mismo handle empleado para el retiro. Sólo admite NTFS y rechaza
identidades ambiguas. Un archivo creado antes de confirmar el diario
se conserva, no se retira por nombre. No se interpreta un registro de
estado no confirmada como autorización de borrado.

Dos compilaciones net48 del candidato son idénticas. El arnés portable
prueba diario, selección y recuperación con un doble de identidad y
archivos reales. Los casos del adaptador Windows no se ejecutaron;
cualificación nativa pendiente. No se afirma recuperar cambios D02/R02
de los que no se dispone de objeto Git o entrega material.

Efecto sobre la RTM
-------------------

La referencia aparece como objeto ausente en el expediente de nueva
reproducción y quedó fijada como ``required_live_ancestor`` en
``requirements/reconciliation.json`` desde ``d64f05f9``. La declaración es
rastreable en Git; no aporta por sí sola el objeto ni su cadena de padres.
Dirección también constató que el objeto falta en su repositorio
integrado no superficial. En el repositorio de desarrollo,
``git merge-base --is-ancestor`` devolvió 128 (objeto no disponible),
no 1 (ascendencia descartada con objetos presentes).

Se conserva la vista previa aun cuando el libro pase sus verificaciones
de estructura, celdas y fórmulas. Para resolver la ascendencia, primero
se necesita un original de procedencia autorizada con el mismo SHA y su
cadena; verificarlo en un repositorio aislado y comprobar la relación
contra el corte exacto. Si se propone operar sobre otra genealogía, se
requiere una decisión explícita de Dirección. No sustituir el SHA ni
promover el libro con base en la nueva reproducción.
