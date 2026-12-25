Selección de audio en el proxy MPEG-TS
=======================================

En D (3c40d67), components/Tasks/TsAudioProxy.xml declara una Task
SceneGraph. El reproductor en components/5ac93.brs inicia StartTsAudioProxy
con URL, cabeceras, idioma, índice y generación VOD. El XML conserva esa
interfaz. El proxy trabaja en el canal, sin depender del puente PC.

Fuente PlantUML ``doc/architecture/diagrams/ts-proxy.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Propiedad de conexiones
------------------------

En D la URL publicada apuntaba a 127.0.0.1 pero el socket sólo fijaba el
puerto. No era posible deducir la interfaz de escucha desde esa URL. Además,
cualquier conexión aceptada podía desplazar la activa antes de leer siquiera
la solicitud. La integración fija 127.0.0.1 antes de Listen(4) y prueba
los puertos 8889 a 8899, cerrando cada intento fallido. Sigue pendiente
observar la interfaz efectiva en Roku OS y comprobar aislamiento desde la
LAN autorizada. No se realizó instalación ni sondeo de red.

RunTsProxy posee la escucha y cada cliente. Publica ready tras
asignar una ruta con generación y UUID nuevo por tarea. OnTsProxyReady
valida nodo y generación antes de entregar la URL a Video. Un cliente nuevo
sólo sustituye el flujo activo si entrega una cabecera completa, GET o HEAD
y la ruta vigente. PendingProxyClient cierra los rechazados. Esta lectura
puede demorar el flujo activo hasta 500 ms por intento (16 KiB como máximo).
La ruta distingue tareas y no acredita identidad del cliente.

ServeClient posee y cierra cada origen. Admite HTTP, tres intentos
incluidas redirecciones absolutas y sólo reenvía las cabeceras de la tarea
a la autoridad original. Las cabeceras de respuesta tienen presupuesto de
8 s y 8 KiB. Los envíos de cabeceras tienen 4 s. Una codificación de
transferencia no soportada interrumpe la operación para evitar tratar el
encuadre HTTP como TS. HEAD termina al devolver cabeceras. Para un rango
simple con inicio explícito se solicita el múltiplo inferior de 188. En
206 se comprueba el inicio recibido y se corrigen Content-Range y
Content-Length al omitir el prefijo. Si llega 200 se conserva el cuerpo
desde cero. No hay soporte para rangos múltiples ni sufijos.

StreamAndPatch acumula hasta 64 KiB, conserva el sobrante entre
lecturas y entrega la cola incompleta intacta al fin de archivo.
SendBytesNonBlocking avanza según los bytes aceptados. En D, un envío
agotado podía confundirse con éxito y perder bytes. Se distingue el fallo
y se corta la transferencia. Los presupuestos de inactividad de lectura y
escritura son de 15 s medidos con reloj. Se consulta stopReq también
con tráfico continuo. Al salir cooperativamente se cierra la escucha.
No se verificó que la resolución DNS, Connect o una parada forzada de la
Task respeten estos plazos o ejecuten la limpieza en hardware.

Integridad y prueba local
--------------------------

ScanAndPatchChunk sigue el primer programa de PAT y reconoce PMT por
PID. D confiaba en las secciones entrantes y podía sobrescribir una sección
adyacente o dar CRC válido a una tabla dañada. La integración requiere
sincronía, inicio de unidad, transporte sin TEI ni cifrado, secciones
vigentes completas con CRC correcto y descriptores dentro de sus límites.
Sólo admite relleno tras la PMT. Una tabla dividida entre paquetes o una
entrada desalineada queda sin reconstrucción. No hay resincronización,
control de continuidad ni seguimiento de varios programas.

Se reconocen tipos 03, 04, 0F, 11, 81 y 87 hexadecimales y datos privados
06 con descriptor 6A, 7A, 7B o 7C. Se usa el primer idioma ISO 639, con
apoyo de audioInfo cuando falta clasificación. El índice explícito
válido precede a la preferencia por español. La primera PMT multiaudio
válida publica pistas e índice. El filtro modifica la señalización,
conserva los paquetes PES y no transcodifica ni cambia el PID del PCR.

.. code-block:: bash

   python3 .agents/tools/ts_proxy.py

Se necesitan FFmpeg, FFprobe y brs (variable BRS opcional).
La evidencia research/runs/exec05/ts_proxy.json registra 113 paquetes de dos
tonos AAC, PID 256 inglés y 257 español. FFprobe encontró sólo 257 en el
programa tras filtrar. La elección manual conservó 256 en la PMT.
Doce variantes incompletas, dañadas o incompatibles permanecieron idénticas.
La prueba ejecuta las rutinas BrightScript y contrasta CRC con una
implementación bit a bit y el vector 123456789. Sustituye la reserva de
roByteArray por un arreglo y los sockets por dobles. Lecturas de 189 y 190
bytes, escrituras de hasta 17, descarte de siete y cola de tres reprodujeron
exactamente la salida esperada. También se contrastan rutas vigentes y
obsoletas. Esto no mide rendimiento, latencia ni reproducción física.

Incremento Worker-01: límites de evidencia
------------------------------------------

La inspección del código conserva el bind de loopback, cierre de intentos
fallidos, ruta de solicitud vigente y cabeceras limitadas a la autoridad
original. Se generó un nuevo medio de dos tonos AAC y FFprobe identificó
los PID 256 y 257 (eng y spa). Es una comprobación del fixture, no del
proxy. Faltan ensayos del ciclo de vida de sockets, temporización de STOP,
lectura y escritura parcial, errores HTTP y cierre con reemplazo simultáneo.
El arnés de regresión integrado no se ejecutó por falta de brs.

Transiciones de inventario (inc-0014)
-------------------------------------

StreamAndPatch conserva el contexto de tarea al recibir tres bloques.
La selección y CRC de la PMT emitida permanecen según la política
existente; el inventario se actualiza al reordenarse o disminuir a una
pista tras un reporte previo. Una PMT repetida no genera otra publicación
registrada y una PMT fragmentada se conserva sin reporte parcial.
El consumidor acepta el reporte vigente del nodo y generación. No se
acredita atomicidad de SceneGraph ni identidad estable entre productores.

Adjudicación de Coordinación 0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se reproducen RED 3/14 y REFACTOR 14/14, las observaciones del
consumidor de inventario, once cabeceras y cinco valores startSec.
Se aceptan provisionalmente ambas correcciones dentro del alcance de
los dobles delimitados; bsc valida sin diagnósticos. La primera PMT
con una pista (PID 263) no publica inventario: T06 queda como
frontera de alcance junto con F01 (opciones de metadatos sin inventario).
H04 requiere rechazo de valores ETag explícitamente contradictorios
en la misma respuesta, sin inferir detección de claves colapsadas H11.
El selector mixto existente pasó con Roslyn/CoreCLR, FFmpeg y brs:
referencia histórica con tres diferencias; versión actual sin ellas.
No se acredita Roku nativo, HTTP nativo, Windows Forms ni N4/N5.
Consultar ``.agents/workspace/playback-lifecycle/runs/coord-0029/disposition.json``.

Primera PMT observada (inc-0015)
---------------------------------

T06 y T07 prueban, con dobles de socket, una primera PMT de una pista
(PID 263) y otra de video sin audio (PID 256). RED 5/16; GREEN y
REFACTOR 16/16 sobre el recorrido de transporte y consumidor. Se
publica el inventario aunque tenga cero o una pista, con índice -1 o
0 respectivamente. Una lista vacía observada no equivale a ausencia
de observación. Las PMT permanecen intactas y sus CRC son válidos;
las repeticiones no añaden publicaciones. El envío fallido T10 conserva
la observación procesada, no acredita bytes entregados. Sin cambio de
política de selección ni de interfaz XML. Véase
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0015/qualification-results.json``.


Continuidad de selección y frontera de entrega (inc-0016)
---------------------------------------------------------

AS01 observa objetivo ordinal 1 y PID preparados 263, 257, 257, 263
al reordenar, repetir y restaurar. AS02 observa índices 1, 0, -1, 1
al desaparecer la pista y cambiar inventario; se preserva política
existente y CRC. AT05 consume 564 bytes; el doble de socket acepta 188
antes de fallar, mientras el inventario procesado reporta PID 263.
No se aceptó el tercer paquete PMT. El consumidor retira inventario
ante error vigente y solicita fallback existente. No se acredita entrega
nativa ni continuidad audible. AT03 no demuestra atomicidad: índice y
JSON siguen separados. Identidades, secuencias y observaciones en
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0016/qualification-results.json``.


Propiedad de recursos y frontera de notificaciones — conciliación AS-IS
-----------------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

RunTsProxy posee el listener, cierra el cliente servido y consume el sucesor
devuelto por ServeClient mientras continúa el ciclo. PendingProxyClient
cierra candidatos que no satisfacen la ruta vigente. ServeClient cierra su
conexión de origen al terminar StreamAndPatch y en las ramas observadas de
error. En P5, una detención inyectada al retornar un sucesor interrumpe su
servicio sin una llamada explícita de cierre sobre éste. No se acredita fuga
ni alcanzabilidad nativa.

StopTsProxy solicita stopReq/STOP y retira observadores y referencia; no
confirma finalización. P6 distingue una invocación explícita de
OnTsProxyError con error vacío vigente (retiro, invalidación y registro de
PlayUrl directo) de ready=false (sin esos efectos). No se acredita emisión
causal de la notificación.

Referencia de recepción: ``XPR-TSK-ASIS-R03-01``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Conciliación residual XPR-TSK-ASIS-R03-03
-----------------------------------------

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R03-03``.

La responsabilidad del listener, cliente actual, sucesor y upstream no termina en el mismo instante. P4/P5/P6 permiten localizar transferencias lógicas, no finalización física. No se amplía la población sólo para aumentar cobertura nominal.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Listener (TS-01, TS-02)
     - RunTsProxy posee listener loopback; P5 cierra listener al terminar en tres trazas.
     - Registrar creación/cierre solicitado por identidad del listener, no sólo ready final.
     - Doble con contador de cierre y puerto lógico; confirmación nativa separada.
   * - Cliente atendido / sucesor (TS-01, TS-02, TS-04)
     - PendingProxyClient devuelve candidato válido o cierra rechazado; P5 sirve y cierra sucesor en camino normal, no observa cierre de sucesor con stop inyectado.
     - Registrar propietario antes/después de retorno, solicitud de cierre de cada identidad, no asumir liberación.
     - Doble de préstamo de recurso con terminales independientes: sucesor devuelto, consumidor servido, cierre solicitado. No afirmar fuga.
   * - Origen / envío parcial (TS-04, TS-06)
     - P4 consume 564 en tres escenarios, acepta 188/188/564; upstreamClosed true; sucesor distingue sustitución de fallo parcial.
     - Contadores independientes de consumo, aceptación y cierre upstream; distinguir sendFailed de motivo y retorno.
     - Doble de transporte con identificador de operación y confirmación simulada separada; nunca entrega real.
   * - PMT e inventario (TS-05, TS-06)
     - P2 consume 1128/acepta 564; segunda observación PMT precede al rechazo de envío. P1 188/0.
     - Correlacionar publicación con paquete procesado, aceptación y entrega (tres oráculos).
     - Doble con secuencia de publicación y aceptación parcial; no repetir P1/P2, prueba nueva sólo con acuse independiente.
   * - STOP y notificaciones (TS-02, TS-03)
     - P6 error vacío vigente retira Task, invalidación y PlayUrl; ready=false no. P5 error vacío en todos los caminos.
     - Registrar petición STOP, retiro de referencia, fin del bucle, cierre por identidad, observación nativa y entrega separadas.
     - Finalización y causalidad de evento requieren SceneGraph/sockets; no convertir doble en evidencia nativa.

Pruebas nuevas propuestas con dobles, sin red; obligaciones de finalización nativa conservadas como dependencia específica.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.

Cualificación sintética residual R03-04
---------------------------------------

El doble de cuatro recursos mantiene consumo, aceptación, publicación, entrega, STOP, cierre solicitado y cierre confirmado por separado. Envío parcial 564/188, publicación antes de rechazo y sucesor no cerrado bajo detención no acreditan entrega ni fuga. Se inyecta cierre fallido y se conserva la discrepancia entre solicitud y confirmación. Los dos controles negativos confunden aceptación o STOP con efectos confirmados.

SEM-05: la vida efectiva del sucesor, causalidad PMT, cierre real y entrega requieren sockets y SceneGraph; las secuencias de operaciones son entradas del modelo, no ejecución de RunTsProxy.

El resultado corresponde únicamente al modelo sintético y sus oráculos.
No constituye aceptación funcional, ejecución nativa ni modificación de
interfaces o políticas. Los productos están pendientes de revisión.


Normalización y trazabilidad del modelo aislado
------------------------------------------------------

Una confirmación tardía de A no confirma el cierre de B. Dos secuencias con el mismo total de confirmaciones identifican recursos diferentes. Se trata de confirmaciones hipotéticas, no de una API productiva ni de cierre físico.

La regresión de casos históricos conserva sus expectativas, observaciones y
veredictos. Los nuevos casos corresponden a MODEL_ORACLE_ONLY. No acreditan
conformidad funcional, causalidad nativa ni una política aprobada.

Evidencia candidata: ``XPR-TSK-ASIS-R03-05`` (ASIS-0004),
``behavior_preservation.json`` y ``source_traceability.json`` en su
prefijo contractual.


Caracterización local integrada (coord-0036)
--------------------------------------------

Una PMT sin PAT vigente, con otro PID o incompleta no sustituye la selección. El proveedor vigente conserva el PID 263 y el ordinal 1 en el control de dos pistas.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.
