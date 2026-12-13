# XPR-W03-BUILD-0018-01 — Unidades integrables

Referencia única: 037c2e137543e379d26672486f69796af0e73fbb.
Los cuatro patches usan contexto normal. Cada JSON fija las preimágenes,
postimágenes y productos registrables. `index.json` fija sus huellas,
dependencias y fronteras. No aplicar en un árbol diferente sin conciliar.

1. Verificar el SHA-256 comunicado del patch y del plan y cada preimagen
   (incluye modo, blob, tamaño y SHA-256; null significa ruta ausente).
   Ejecutar `git apply --check` y aplicar sólo la unidad adjudicada.
2. Confirmar las postimágenes exactas y crear un commit integrado efectivo.
   No sustituir el padre local de Worker-03. No copiar ningún manifiesto
   experimental.
3. BLD07 incorpora `research/register_workspace_products.py`. Para cada
   unidad aceptada, después de su commit, ejecutar el registrador con el
   plan y su SHA-256 adjudicado independientemente. Confirmar por separado
   el manifiesto actualizado. La política mutable no se registra como
   artefacto de bytes activos inmutable; su identidad inicial queda en el
   hallazgo registrado y las dos huellas están en el índice de unidades.
   Si BLD07 aún no está aceptada, registrar los productos con el mecanismo
   vigente de Coordinación contra el commit efectivo; esto no impide la
   prueba de la unidad independiente.
4. Para incorporar también AP01-AP05 después de BLD07, adjudicar y aplicar
   BLD07-AP-transition.patch sobre la postimagen de la política BLD07.
   Verificar pre/postimagen del índice. No editar el registro histórico.
   Comunicar la nueva huella de política por separado.
5. Ejecutar el verificador global con `--baseline` y
   `--evolution-sha256` comunicada independientemente. No derivar la
   autorización de bytes sin verificar. Ejecutar las pruebas por unidad.

Los commits y registros experimentales son evidencia de prueba, no
adjudicación de Dirección ni revisión integrada definitiva. El bloqueo
PE/X02 no afecta BLD07 ni el empaquetado. BLD03/BLD05 no agrega proyectos
paralelos: usa W02. Las páginas RST de las otras tres unidades son
independientes; su incorporación al índice Sphinx debe conciliarse al
activar las unidades elegidas. No se acreditó renderizado Sphinx.
