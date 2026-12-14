R-01 · Cancelación del sondeo de códecs
=======================================

Al vencer los 4 segundos de espera de un manifiesto HLS,
``ProbeHlsManifest`` ahora solicita una cancelación y devuelve la misma
cadena vacía. En 69f16db la espera devolvía ``invalid`` y la comprobación
genérica del tipo de evento terminaba la función sin llamar a
``AsyncCancel``. La omisión se reprodujo con transporte simulado.
No se comprobó una fuga en Roku.

En ``components/Tasks/CodecProbeTask.brs``, ``ProbeSingleItem`` puede
solicitar un sondeo cuando faltan metadatos de códec. Si la ruta
termina en ``.m3u8``, ``ProbeVariantBytes`` llama a ``ProbeHlsManifest``
y puede pasar al siguiente candidato si el resultado es vacío.
Cancelar al vencer el plazo permite avisar al transporte anterior antes
de que se inicie otro intento. Se conserva el manejo de respuestas HTTP,
eventos ajenos e intentos que nunca iniciaron.

Prueba reproducible
-------------------

Desde la raíz ejecutar ``python3 .agents/tools/probe.py`` con brs 0.45.0.
El programa exige reproducir exactamente la falla histórica y cumplir los
13 casos en el árbol actual. Antes de corregirlo falló el caso de espera
vencida en ambos árboles. Después, dos ejecuciones produjeron el mismo
registro. Cada fila muestra el resultado, las esperas solicitadas en
milisegundos, las cancelaciones y los borrados de archivo temporal.
En las pruebas de archivo y portal el primer booleano indica si el
resultado fue ``invalid``.

El programa extrae las funciones BrightScript y sustituye solicitudes,
puertos, esperas, eventos, borrado y construcción de los datos de portal.
No abre conexiones. Se verificaron las cuatro firmas AVC y HEVC, el
rechazo de inicio, un evento ajeno, una respuesta 503 y una lista sin
pistas reconocidas. Las otras tres rutas ya cancelaban al vencer el plazo.

* ``ProbeSupportsRange`` espera 4 segundos y acepta HTTP 206.
* ``FetchByteRange`` espera 5 segundos y pide eliminar el temporal.
* ``ProbeOp`` espera 6.5 segundos por origen e intenta hasta cuatro de cinco
  destinos sintéticos.

Falta comprobar en equipo autorizado el cierre efectivo del transporte.
Usar un origen local con respuesta demorada, repetir cambios de contenido
durante el sondeo y comparar solicitudes activas, memoria y eventos tardíos
frente al estado inicial. No registrar direcciones ni encabezados reales.

.. literalinclude:: ../../../research/runs/probe.log
   :language: text
