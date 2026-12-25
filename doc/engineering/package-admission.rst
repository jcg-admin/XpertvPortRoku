Fachada de empaquetado y admisión experimental
==============================================

XPR-W03-BUILD-0021-01, propuesta independiente BLD04. La interfaz
``package_channel.py --historical NOMBRE --destination DESTINO`` delega
exclusivamente en ``build/historical-zip.sh``. El constructor y la
admisión históricos pertenecen a Worker-01; no se repiten sus políticas.
No se ejecutaron nuevas construcciones históricas.

Para Channel.zip experimental, el target Python reutiliza
``.agents/tools/packages.py``. Requiere un manifiesto de entradas y salida
adjudicado externamente: revisión ancestral, perfil, entradas con tamaño
y SHA-256, tamaño y SHA-256 final. La identidad del manifiesto se comunica
por separado. Copia y verifica las entradas en staging privado; valida
CRC, multiplicidad, contenido y salida; publica sin reemplazo. La
fachada Package.proj es opcional y no se evaluó mediante MSBuild.

Se obtuvo un ZIP experimental de 1,498,949 bytes para la revisión
74992ee0e19e53abe13d359ea3be6316f422666b, versión 2.0.50. Su hash coincide
con coord-0020. La propuesta original del Worker no constituía una
autorización; la adjudicación independiente se registra a continuación.

Adjudicación coord-0025
-----------------------

Se admite la fachada independiente. Las 76 entradas de optimized se
verificaron desde los blobs de la revisión 74992ee0 y la salida coincide
con la autorización coord-0020. No se repitieron ZIP históricos.
Identidad del manifiesto de entradas autorizado: SHA-256
70dcb1cc434808303f231d342efd3335291716bcd54dae1746085708687708e9.
Sólo optimized de esa revisión; no autoriza otro perfil ni revisión.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

La identidad de una copia y la selección de lote no confieren autoridad ni garantizan una operación atómica. La verificación posterior a sonda sigue siendo parcial.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q01-03
------------------------------------------

La cualificación residual distinguió CLI, API directa y check-only. La propuesta de staging único conserva limpieza ante fallo de sonda, rechazo de licencia pendiente y destino parcial sin profile.json. La API directa mantiene pendiente la procedencia independiente del dict de adjudicación. Las copias verificadas y la identidad del inventario no confieren permisos.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0002/XPR-TSK-ASIS-Q01-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q01-04
-----------------------------------------------

La CLI verifica la huella externa del documento mediante ``load_approval``; la API directa recibe una estructura del llamador. El modelo puro distingue identidad esperada independiente, identidad de bytes y vinculación al inventario. Tres fallas RED y cinco pruebas GREEN del modelo no constituyen una fuente institucional de autorización.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0003/XPR-TSK-ASIS-Q01-04/evidence.json``. Adjudicación pendiente.
