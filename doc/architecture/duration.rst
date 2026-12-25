Duración estimada de video TS
==============================

XPR-EXEC-05, sección 10. El reproductor de ``components/5ac93.brs`` entrega
URL, cabeceras y generación a ``Tasks/VodDurTask``. La tarea sustituye
cualquier cabecera Range heredada. La segunda petición usa el tamaño
obtenido en la primera. Si el objeto mide menos que la ventana, los
intervalos se superponen y pueden cubrir el objeto completo.

Fuente PlantUML ``doc/architecture/diagrams/duration.puml``, versión 1.1.0 candidata; SVG pendiente de render.

El origen debe responder 206 con Content-Range en bytes. Se cotejan
principio, fin, total decimal de hasta 15 cifras y tamaño en disco.
Una respuesta 200 podría descargar el objeto entero antes de que
llegue el evento. La comprobación limita la lectura en memoria.
Sigue pendiente medir en Roku el uso de disco, el comportamiento de
AsyncCancel y la posible supervivencia de temporales si STOP interrumpe
la tarea antes de DeleteFile. Los nombres incluyen la identidad de
roUrlTransfer para separar solicitudes simultáneas.

Se busca sincronía en tres paquetes de 188 bytes. Se conserva el primer
PTS de video y el último de ese PID en la cola. Se comprueban indicadores
PES, marcadores y errores TS. Una discontinuidad señalada en los paquetes
examinados del PID elegido invalida el cálculo. El intervalo en ticks de
90 kHz se trunca a segundos y debe estar entre 61 y 43199. Un retroceso
puede representar reinicio o vuelta de 33 bits. Queda sin publicar,
igual que una respuesta incompleta. La tarea no detecta discontinuidades
en la zona omitida, cambios de entidad del mismo tamaño ni el tiempo del
último cuadro. El orden de presentación también puede diferir del de
transmisión.

Prueba y lección
----------------

Ejecutar ``python3 -B .agents/tools/duration.py`` con brs 0.45.0 en
``../.xpr/node_modules/.bin``. La salida esperada se conserva en
``research/runs/exec05/duration.txt``. El arnés sustituye las lecturas
en RunVodDur, la espera del puerto en ReadVodRange y los nodos de
SceneGraph en OnVodDurDone. Ejecuta la aritmética y el recorrido TS
del canal sin conexiones. Un objeto simulado de 8 GiB da 90 segundos.
Cambiar un byte del total de la cola impide la publicación.

Desuscribir el evento y detener la tarea puede dejar eventos en cola.
Se comprueban por separado otro nodo de la misma generación y una
generación anterior. Ambos conservan los 15 segundos iniciales.
Sólo el evento vigente los cambia a 150. Esta prueba protege el estado
del reproductor aun cuando la cancelación del transporte tarde.

Incremento Worker-01: identidad de entidad
------------------------------------------

Dos respuestas 206 de objetos distintos pueden compartir tamaño y PID.
Una muestra con PTS 90000 y otra con PTS 8190000 produce 90 segundos aun
si las entidades son distintas. El contraejemplo independiente no ejecuta
VodDurTask. Se propone usar un ETag fuerte y condicionar la segunda
petición mediante If-Range, contrastar el validador y descartar cualquier
respuesta incompatible. Si no hay validador fuerte, la estimación queda
sin identidad demostrada; no se afirma duración exacta. Los límites de
transferencia, limpieza de temporales y cancelación física siguen abiertos.
No se modificó el algoritmo sin poder ejecutar las pruebas BrightScript.

Incremento Worker-01: validadores contradictorios
-------------------------------------------------

BUILD-0024-01: brs 0.45.0 ejecutó el arnés RunVodDur de inc-0003 con
lectura y extractor sustituidos. RED [90,90,0] ante etiquetas de entidad
iguales, distintas y cancelación. El candidato acotado conserva el ETag
de la respuesta 206 y rechaza dos valores no vacíos contradictorios antes
de extraer el PTS final. GREEN y REFACTOR [90,0,0]; las 28 observaciones
de .agents/tools/duration.py se conservan. Bsc valida el canal modificado.
No se establece una política nueva para ausencia o debilidad del
validador, ni se acredita la recepción real de ETag vía roUrlTransfer,
If-Range o la limpieza física del temporal.

El fixture gap.ts ejecutado con las rutinas ExtractPtsFromTs,
VodVideoPts y VodPtsSeconds aisladas da PID 256, PTS 3600/8456400 y
93 s. La identidad de representación no demuestra continuidad PTS
intermedia. Esto es una estimación, no duración de presentación. Véase
``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0013/observations/qualification-results.json``.

Recepción de Coordinación 0026
------------------------------

Se reprodujeron RED [90,90,0], GREEN [90,0,0] y las 28 regresiones
con brs 0.45.0; bsc 0.73.9 validó el canal integrado. La corrección
rechaza ETag explícitamente contradictorios, sin demostrar adquisición
nativa de cabeceras, validez de ETag débiles ni continuidad de PTS.

Frontera de cabeceras (inc-0014)
--------------------------------

Once casos con dobles de ReadVodRange preservan las observaciones de
rango y cancelación. Nombres ETag con distinta capitalización pueden
conservar valores contradictorios en un mapa sensible a mayúsculas;
el lector actual retiene el último. La representación nativa y política
de repetición siguen pendientes. No se cambia la corrección de inc-0013
ni se acredita identidad fuerte o continuidad PTS por ETag coincidente.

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

Contradicciones dentro de una respuesta (inc-0015)
--------------------------------------------------

ReadVodRange rechaza ETag visibles distintos aunque los nombres de
cabecera tengan capitalización diferente. RED 10/13, GREEN y REFACTOR
13/13; H04, H12 y H13 discriminan. H05 (repetición idéntica) y H11
(mapa que ya colapsó claves) se conservan. Se reproducen las 28
observaciones anteriores y [90,0,0] inter-respuesta. Los dobles no
acreditan representación nativa de cabeceras ni identidad fuerte;
93 s permanece una estimación de muestras PTS extremas.
Véase ``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0015/qualification-results.json``.


Separación de entidad, PTS y estimación — conciliación AS-IS
------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

RunVodDur usa la muestra inicial (0–65535) y la final (hasta 131072 bytes),
compara total y validadores explícitos no vacíos, y obtiene PTS extremos del
mismo PID. ReadVodRange y VodRangeTotal comprueban 206, Content-Range y
tamaño; el mapa de cabeceras puede haber colapsado valores antes de
observarlos. Inc-0015 es la revisión de las 13 observaciones H01–H13,
posterior a la corrección inter-respuesta de inc-0013.

ExtractPtsFromTs rechaza discontinuidades visibles en los paquetes
examinados, no en el tramo intermedio. VodPtsSeconds descarta el retroceso y
aplica límites existentes al delta de 90 kHz. El fixture unsampled-pts (PID
256, 3600/8456400) produjo 93 s, una estimación de muestras, no duración de
presentación. No se impone nueva política para ETag fuerte, débil o ausente.

Referencia de recepción: ``XPR-TSK-ASIS-R04-01``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Conciliación residual XPR-TSK-ASIS-R04-03
-----------------------------------------

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R04-03``.

La diferencia histórica de ReadVodRange está delimitada por rutina y hash. La admisión de dos muestras no prueba identidad fuerte ni continuidad intermedia; el límite de tamaño observado no es una cota previa de escritura. 93 s es una estimación histórica.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - ReadVodRange histórico frente al actual (DUR-01, DUR-03)
     - Diferencia única: etagSeen y comparación de valores contradictorios visibles de claves case-insensitive; antes se retenía el último encontrado. H04/H12/H13 rechazan contradicción, H05 admite igualdad; H11 no recupera colapso previo.
     - Comparar bytes de rutina histórica/actual y aceptación de mapa visible; no inferir encabezados ocultos.
     - Identidad fuerte de entidad sólo con validador y correlación adecuados; no cambiar protocolo.
   * - Cambio de entidad entre muestras (DUR-01, DUR-03)
     - RunVodDur exige total igual y ETag no vacíos iguales; H02/H03 permiten ausencia/debilidad. Primera muestra 0..65535; final últimos 131072.
     - Oráculo de admisión de muestras: 206, inicio/fin/tamaño/total, contradicción visible; distinguir entidad efectiva.
     - Respuesta con total igual, validador ausente/débil y contenido cambiado: no deducir identidad.
   * - Discontinuidad PTS no muestreada (DUR-02, DUR-03)
     - Fixture histórico PID 256, 3600/8456400; delta entero 93 s. VodPtsSeconds descarta last<=first y <=60 o >=43200; ExtractPtsFromTs examina muestras.
     - Comprobar resultado de estimación y discontinuidad visible por separado. Dos historias con mismos extremos pueden diferir en medio.
     - Tramo intermedio o referencia temporal independiente; nunca duración exacta por extremos.
   * - Cancelación y temporal (DUR-04, DUR-05, DUR-06)
     - H08 rechaza con una AsyncCancel; FetchVodRange llama DeleteFile al retorno sin comprobar resultado; STOP retira referencia y cerca callback.
     - Registrar solicitud cancelación, retorno, intento y resultado de borrado, ausencia posterior del archivo; oráculos separados.
     - Doble de filesystem con borrado fallido y terminal interrumpido, sin archivos reales de producción; confirmación nativa pendiente.

No se repiten H01–H13 ni se ejecutan transferencias. Se propone validar oráculos de cancelación/borrado en arnés sin efectos externos.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.

Cualificación sintética residual R04-04
---------------------------------------

El mapa visible de cabeceras distingue ETag igual, contradictorio, ausente y débil. Dos entidades de igual total sin ETag superan la comparación visible sin ser iguales. Dos secuencias de PTS con extremos iguales estiman 93 s, pero una tiene retroceso intermedio. El temporal permanece tras cancelación y tras borrado simulado fallido. Los controles negativos de extremos y borrado son rechazados.

SEM-02/SEM-05: requiere validadores reales, continuidad temporal y comprobación independiente del recurso; 93 s histórico no es duración exacta.

El resultado corresponde únicamente al modelo sintético y sus oráculos.
No constituye aceptación funcional, ejecución nativa ni modificación de
interfaces o políticas. Los productos están pendientes de revisión.


Normalización y trazabilidad del modelo aislado
------------------------------------------------------

Valores ETag débiles iguales y tamaño igual no prueban identidad. Tres secuencias con los mismos extremos estiman 93 segundos; una es estrictamente monótona y las otras no. El modelo no valida HTTP ni continuidad PTS completa.

La regresión de casos históricos conserva sus expectativas, observaciones y
veredictos. Los nuevos casos corresponden a MODEL_ORACLE_ONLY. No acreditan
conformidad funcional, causalidad nativa ni una política aprobada.

Evidencia candidata: ``XPR-TSK-ASIS-R04-05`` (ASIS-0004),
``behavior_preservation.json`` y ``source_traceability.json`` en su
prefijo contractual.
