Caracterización directa de Roku
===============================

Las suites ejecutan las funciones de los archivos productivos completos,
sin copiar algoritmos ni iniciar tareas de red. Se prepara exclusivamente
el estado inicial requerido por las funciones. Los datos son sintéticos.
No se requieren dispositivos, Rooibos ni servicios externos para estos
casos. El intérprete brs 0.45.0 no equivale a un Roku físico.

Desde la raíz del repositorio, con el toolchain local recuperado::

    tools=/mnt/data/xpr-local-tools
    channel='xupertv-roku'
    brs="$tools/brs/node_modules/.bin/brs"
    "$brs" -r "$PWD/$channel" \
      "$channel/source/ChannelUtilities.brs" \
      "$channel/source/TsAudioLanguagePolicy.brs" \
      "$channel/components/Tasks/TsAudioProxy.brs" \
      tests/roku/TsAudioProxyTests.brs
    "$brs" -r "$PWD/$channel" \
      "$channel/components/Tasks/manifest_proxy.brs" \
      tests/roku/ManifestProxyTests.brs

Cada ejecución debe terminar con código cero, 19 o 12 líneas PASS,
respectivamente, ninguna línea FAIL y un resumen FAILURES= 0. El
intérprete no convierte por sí mismo las aserciones fallidas en un código
de salida distinto de cero. No considerar únicamente el código de salida.
Las suites se ejecutan por separado para conservar el ámbito de funciones
de cada componente. Las advertencias sobre Task no acreditan SceneGraph.

TsAudioProxy: solicitudes vigentes y obsoletas, métodos y protocolos,
prioridad de seis idiomas, tokens, URL y dígitos de rango. ManifestProxy:
secuencias iniciales, duplicados, listas atrasadas, huecos y cambio de
origen. No se prueba transporte, reproducción ni selección audible.

El registro de Coordinación documenta las primeras ejecuciones y su
procedencia. BrighterScript 0.73.9 valida el canal sin crear paquetes ni
desplegar. El dispositivo físico y sus efectos permanecen pendientes.


Caracterización local integrada (coord-0036)
--------------------------------------------

Ejecutar tests/roku/replay_sessions.sh con tools y results absolutos, destino de resultados ausente y coverage=on para la pasada instrumentada. Verificar las 352 aserciones y la salida del ejecutor.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.

Pruebas dirigidas permanentes y loopback
---------------------------------------

Ejecutar con Node 22.16.0, el intérprete brs 0.45.0 fijado por el lock
y Python 3.12, desde el repositorio:

.. code-block:: sh

   python -B .agents/tools/roku/run_product_probes.py --brs /ruta/al/brs
   python -B .agents/tools/roku/run_hls_loopback.py --brs /ruta/al/brs --ffmpeg /ruta/al/ffmpeg

La primera orden prueba cuatro casos del proveedor de inicio y ocho
del aviso VOD con dobles de aplicación; usa los cuerpos productivos y
no necesita expedientes históricos para ejecutarse. Con ``--suite`` y
``--revision`` (commit completo) repite una preimagen RED.

La segunda orden inicia un servidor con puerto efímero en
``127.0.0.1``, sin DNS ni destinos externos. Entrega dos playlists
solapadas a ManifestProxy, verifica el orden de los cuatro segmentos y
los vuelve a recibir y decodificar. Los segmentos son un patrón visual
sintético original, H.264 silencioso; sus hashes se cotejan al iniciar.
FFmpeg se usa como verificador del laboratorio, no como requisito de
reproducción del canal. En brs, HTTP usa el adaptador Python porque el
intérprete no implementa roUrlTransfer ni roStreamSocket. No se afirma
transporte SceneGraph, salida audiovisual física ni ejecución OTA.

Estas suites no se agregan al recuento existente de 362.

Portal y catálogo, sin contactar el Portal real
-----------------------------------------------

.. code-block:: sh

   python -B .agents/tools/roku/run_portal_loopback.py --brs /ruta/al/brs

El servidor HTTP escucha sólo en loopback y reproduce tres respuestas
controladas: 403 con cuerpo exitoso, 200 malformado y 200 válido con los
mismos bytes que el 403. El adaptador entrega la respuesta a los
callbacks productivos de catálogo y parseo. Verifica nodo vigente y
sección en vivo; un resultado retirado no cambia la caché. El diagnóstico
ParseJSON del 200 malformado es esperado y se valida de manera estricta.
No se acredita XuperTask nativo, renovación, autenticación ni el Portal
real. Los controles son independientes de la campaña Roku vigente.

Separación progresiva de herramientas
------------------------------------

El ejecutor HTTP reutilizable ahora está en
``.agents/tools/roku/run_hls_loopback.py``; el fixture sintético y las
aserciones BrightScript permanecen en ``tests/roku/fixtures/hls-loopback/``.
La reproducción positiva y la de segmento ausente tienen resultados
byte por byte iguales antes y después de mover el ejecutor. El traslado
no califica transporte nativo ni reproducción física.

La clasificación individual de los 60 archivos está en el expediente
``coord-roku-runtime-semantic``. Se distinguen los ejecutores activos
de los kits en custodia. Los expedientes congelados se consultan en su
revisión, no se reescriben para seguir una ruta vigente.

En cada cambio ejecutar
``node build/roku-only/node/guard_roku_python.mjs``. Comprueba la lista
temporal de 59 rutas, rechaza altas y también excepciones que ya no
existen. ``--no-python`` exige cero archivos y falla mientras haya rutas
por migrar. La prueba mide Python en el árbol de pruebas, no el runtime.
