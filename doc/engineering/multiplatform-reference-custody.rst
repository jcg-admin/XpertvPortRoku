Custodia reproducible de referencias multiplataforma
====================================================

El inventario ``multiplatform-reference-inventory.json`` fija la ruta
canónica de Library, el rótulo o metadato de versión, el tamaño y el
SHA-256 medido al recibir los originales. No confundir la versión del
aplicativo incrustado en el ZIP macOS con una versión de su contenedor.
La ausencia de una etiqueta de revisión del proveedor no se subsana
adivinando un commit: el SHA identifica los bytes exactos.

Procedimiento
-------------

#. Listar ``Roku/References`` con Library y guardar el resultado completo y
   sin modificaciones en un espacio autorizado.
#. Desde la raíz del repositorio, ejecutar
   ``python -B .agents/tools/roku/reference_custody.py plan <lista.json> <destino-relativo>``.
   Enviar ese JSON al mecanismo oficial de descarga en la computadora
   seleccionada. No obtener ni guardar enlaces de descarga temporales.
#. Ejecutar
   ``python -B .agents/tools/roku/reference_custody.py restore <custodia-privada> --incoming <destino>``.
   La custodia debe estar fuera del árbol Git. Conserva objetos originales
   y fuentes seleccionadas por SHA. Los binarios y recursos no fuente no
   forman parte de la extracción analítica.
#. Sin repetir la transferencia, volver a ejecutar ``restore <custodia-privada>``.
   Se verifican los cinco originales y las fuentes extraídas. En otra
   computadora o si no persiste la custodia, repetir desde Library sin
   pedir otro adjunto. Una versión o digest diferentes no reemplazan el
   original en silencio.

Separar faltante en la lista, denegación de autorización de materialización,
error de transferencia, discrepancia SHA, extracción y custodia. Si Library
omite o niega una entrada, no saltar su decisión usando enlaces alternos.
Los árboles no se importan, compilan ni se ejecutan. No contienen artefactos
de liberación de XpertvPortRoku y no se incorporan a sus bundles.

Contraste verificado
--------------------

* Jixen ``service/provider.js``, Hisense ``server/upstream/catalog.cjs``
  y ambos árboles ``magis.js`` (webOS y la app incluida en macOS)
  distinguen el formato de video declarado y la codificación, y eligen
  entre TS y MP4 para VOD. No fijan por sí mismos el códec efectivo del CDN.
* Windows ``XuperCore/Catalog.cs`` contempla HLS para TV en vivo y un
  contrato de VOD con destino TS. No se infiere el códec de esas rutas.
* Hisense ``server/remux.mjs`` copia video; conserva AAC compatible o
  convierte el audio seleccionado a AAC estéreo. Es procesamiento del
  servidor de referencia con MP4 fragmentado. No es un motivo para exigir FFmpeg a Roku.
* El código de otros clientes es evidencia de sus rutas, no una medición
  de disponibilidad Portal/CDN, capacidades de Roku ni conformidad de C06.

Catálogo y diagnóstico
---------------------

Jixen separa la clave de columna y página, la respuesta visible y la
renovación en segundo plano. También distingue al dueño vigente de la
solicitud. Esto orienta el diseño; no acredita que una página retenida
sea completa. En Roku el total ausente se trata como desconocido, no
como cero: el usuario puede pedir otra página sin barrer el catálogo.
No se copian plazos, rutas ni mecanismos externos de la referencia.

Para el diagnóstico del reproductor, la separación entre inicio y fin
de buffering y el retiro del intento anterior son patrones aplicables.
Los registros futuros deben contener códigos y conteos, no direcciones
de medios, credenciales ni texto libre extraído de respuestas.

Foco y acciones en TV
---------------------

Jixen distingue reposo, selección y foco mediante relleno, contraste y
contorno. En Roku se recupera el acento azul y se conserva el contorno
de las acciones del detalle y del reproductor. Los colores semánticos de
error, reproducción en vivo y favoritos se mantienen. La paleta propia
no cambia la apariencia de los diálogos que dibuja Roku OS.

Prioridad de sinopsis
---------------------

En Jixen el cliente Portal toma la descripción recibida antes del campo
genérico de sinopsis. La normalización de episodios reconoce además
alias cortos y no depende de una traducción en el dispositivo. El selector
de Roku conserva esa prioridad para el mismo título o episodio y omite
valores vacíos o malformados. No determina el idioma por el nombre del
campo ni modifica el idioma de la solicitud. Si el proveedor sólo entrega
una sinopsis en otro idioma, se conserva tal cual. No se agrega un servicio
externo.
