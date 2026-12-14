Selección y liberación de subtítulos externos
=============================================

T05 · WS07, WS13 y WS14. En VideoPlayer la selección externa comparte el
estado de presentación con las pistas nativas. La prueba usa el código de
``components/5ac93.brs`` y ``components/Tasks/8f036.brs`` de la base
69f16db y del checkout actual. Ejecutar desde la raíz con brs 0.45.0::

   python3 .agents/tools/subtitles.py

M-01 · Respuestas obsoletas
----------------------------

En la base, LoadSub reemplazaba la URL pendiente sin retirar el observador.
OnSrtParsed asociaba cualquier respuesta a la última URL. La simulación
reprodujo la sustitución del texto y de la caché incluso al entregar A
después de B. Reaparecía contenido al apagar la pista o cerrar el video.
Además, un resultado vacío impedía descargar la pista otra vez.

Ahora LoadSub llama a SubOff antes de consultar la caché. SubOff quita
el observador, solicita STOP y libera la referencia. La tarea que produce
el evento debe coincidir con el nodo activo. Comparar sólo la URL sería
insuficiente para dos peticiones de la misma pista. El primer resultado
vigente retira el observador y sólo guarda datos no vacíos. El cambio de
contenido, la entrada a TV en vivo y el cierre invocan ResetSubContent
para descartar pistas y caché. El cambio de calidad del mismo contenido
mantiene el mecanismo previo de conservación.

Se ejecutaron diez controles con eventos simulados. Fallaron nueve en
la base y pasaron los diez tras el cambio. La entrega vigente fue el
control positivo. Se cubren las llegadas tardías antes y después de la
respuesta vigente, caché, URL repetida, apagado, reintento y cierre.
Las llamadas de entrada a VOD y TV se verifican por inspección automática.

M-03 · Temporales de descarga
-----------------------------

RunSrt descargaba a un archivo temporal sin solicitar su eliminación.
Ahora solicita DeleteFile justo después de intentar la lectura y antes
de decodificar o recurrir a GetToString. La prueba sustituye el transporte,
la lectura, el borrado y los decodificadores por dobles. La última columna
cuenta peticiones de borrado. No hubo ninguna en la base. Ahora hay una
por descarga completada, incluso en error HTTP, lectura fallida, texto
vacío o inválido. Una URL vacía no crea archivo ni solicita borrado.

La simulación no mide el tiempo real de cancelación ni prueba el borrado
físico. En Roku falta interrumpir una descarga durante GetToFile, verificar
la limpieza del archivo incompleto y observar la programación de eventos
de SceneGraph. STOP por sí solo no demuestra que una transferencia
síncrona haya terminado.

.. literalinclude:: ../../research/runs/subtitles.log
   :language: text
