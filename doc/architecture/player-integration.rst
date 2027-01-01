Integración de VideoPlayer con las tareas VOD
====================================================

XPR-EXEC-05. La fusión de tres vías entre 9f85e2c y la línea D usó
8656d3b como ancestro. VideoPlayer.xml incorporó la carátula, el panel
de progreso y los controles de reproducción. En 5ac93.brs se resolvieron
siete conflictos de texto. El selector de calidad distingue alturas
desde 360p y ordena por resolución y puntuación. El menú de audio
conserva las etiquetas cortas de :doc:`/architecture/selector` y el filtro de
identificadores vacíos o duplicados. Se admite también el campo Id.

La clasificación reconoce es-MX y es-LA y conserva el control negativo
para American English. Una pista sin idioma o con valor und admite
una sugerencia posicional de la variante. Una pista explícita en francés
no debe convertirse en español por ese mecanismo. Se descartó el registro
completo de pistas y la decisión definitiva al recibir una lista inicial
sin español. El descubrimiento puede continuar tras esa notificación.

Ciclo de reproducción
---------------------

El sondeo entrega URL y cabeceras a LaunchVodStream. Para TS por HTTP
con idiomas múltiples se puede solicitar un índice manual o activar
el proxy al detectar español en una pista posterior. El índice solicitado
queda separado del índice comunicado por la tarea. El reproductor
conserva la posición al cambiar pista y vuelve a la URL directa al
fallar el proxy. Las rutas HTTPS, el puente y los otros formatos quedan
fuera de ese selector por índice. Las opciones inferidas de audioInfo
son provisionales hasta que se obtienen los datos de la tabla PMT.

El cambio de variante puede reemplazar tareas sin cambiar vodGen.
Por ello el reproductor comprueba también el nodo emisor antes de aceptar
la URL local, las pistas, el error, el resultado del sondeo o la duración.
RetireVodSelection retira observadores, señala la cancelación y descarta
el temporizador anterior. Si existe un SID, solicita la parada al puente
que lo emitió antes de perder la referencia. Una respuesta antigua de un
temporizador tampoco puede iniciar la variante nueva.

Reproducción de los controles
-----------------------------

Desde la raíz del proyecto, con :doc:`/engineering/toolchain` disponible::

   source build/env.sh
   python3 -B .agents/tools/player_integration.py
   for control in audio selector epochs session_stop quality subtitles
   do
       python3 -B research/"$control".py || exit 1
   done

La captura en ``research/runs/exec05/player.txt`` conserva las filas del
ensayo y sus regresiones. Las dos primeras inyectan nodo y generación
anteriores. Las dos siguientes aceptan la tarea vigente y comprueban el
retorno directo tras el error y una notificación tardía. Las filas 5 a 7
contrastan HTTPS y HTTP y el cambio manual en el segundo 42. Las tres
últimas verifican prioridad manual, selección con Id y orden de calidad.

El ensayo ejecuta las funciones BrightScript con eventos simulados.
Sustituye la reproducción, la creación de tareas y la interfaz gráfica.
Quedan por validar en SceneGraph el descubrimiento real de pistas, la
continuidad audible al cambiar índice y el momento efectivo de cierre
de sockets. La simulación no acredita N5.

Incremento Worker-01: parada sin SID
------------------------------------

``OnControlChanged`` retiraba la tarea local y llamaba a ``StopPcBridge``
si ``bridgeUsed`` era verdadero. Sin SID, la solicitud POST /stop carecía
de la cabecera X-XuperTV-Sid; podía afectar un productor que no fuera el
retirado. Se conserva la llamada dirigida cuando existe SID y se elimina
la llamada global desde esta ruta pendiente. El host local se limpia si
no hay identidad remota. No se altera el contrato histórico de StopPcBridge
ni las fuentes del puente. Una solicitud ya aceptada sin SID puede seguir
activa: cancelar el nodo local no cancela necesariamente el productor.

Se requiere un contrato de cancelación por identidad de solicitud y host,
con idempotencia y resolución de carreras en el servidor. La propuesta
no está integrada. Los controles estáticos de Worker-01 fallaron antes
del cambio y pasan después. El arnés BrightScript queda pendiente por
falta del simulador. El comportamiento real de la entrega de eventos de
SceneGraph no se verificó. El aviso nativo de pistas tampoco transporta
una identidad del ContentNode anterior; comprobar esa frontera en Roku.

Confirmación de intención de audio (inc-0014)
---------------------------------------------

El menú registra lista y contexto de reproducción; OK revalida ambos.
Si cambia el significado del cursor se redibuja y se requiere otra
confirmación. Las opciones TS se basan en inventario observado cuando
existe, sin reintroducir alternativas de metadatos de variante.
Se preserva el ciclo rápido sobre inventario actual. Las pruebas usan
rutinas reales con dobles de Video y Task; no prueban SceneGraph nativo.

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

Inventario inicial observado (inc-0015)
---------------------------------------

Los reportes efectivos T06/T07 se entregan al consumidor real. El estado
sin observación permite las opciones derivadas de metadatos; tras observar
cero o una pista no se confirman esas opciones tsidx. En el arnés RED OK
provoca un inicio; GREEN y REFACTOR no lo provocan y conservan la
revalidación de inc-0014. No se modifica 5ac93.brs en este incremento;
no se declara atomicidad nativa ni se reclasifican A02--A05 o A09.


Vigencia de seek y notificaciones (inc-0016)
--------------------------------------------

SK01--SK04 confirman captura >3, consumo único y resets de seek en los
recorridos probados. SK05 conserva 12 durante fallback hasta playing;
un timer duplicado no reinicia otra vez. Error Bridge consume la
intención sin restaurarla. Playing sin identidad de intento, inyectado
sobre el mismo Video, puede consumir una nueva intención de 19; no se
acredita que sea un aviso tardío nativo. AT01/AT02 rechazan nodos y JSON
retirados y el cambio detectado por doble lectura. AT03 admite mezcla de
índice vigente y JSON anterior en intercalado sintético. AT04 observa
dos solicitudes PlayUrl para dos ready vigentes; error/stop retiran
propietario y fallback se solicita una vez. Requieren adjudicación la
procedencia de Video, idempotencia de ready y coherencia de campos.
AS03 conserva objetivo manual al reemplazar productor, sin demostrar
identidad de pista. AS04 exige nuevo OK para distinto serial incluso si
la lista coincide. No se cambia interfaz ni selección. Véase evidencia
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0016/qualification-results.json``.


Frontera de intención de seek y playing — conciliación AS-IS
------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

TryStartVodViaBridge consume pendingVodSeek al formar startSec, antes de
obtener el resultado. El error vigente no restaura por sí mismo esa
intención. SwitchVodVariantByIndex conserva CurPos bajo su condición actual;
OnVideoState consume un pendiente positivo al observar playing en modo VOD.
El estado observado, la escritura de seek y su aplicación efectiva son
distintos.

F01/F02 y F17 delimitan el consumo anticipado: S1 observa playing antes del
nuevo lanzamiento; B3 cerca el resultado Bridge retirado pero el playing de
otro nodo inyectado consume el seek sobre el Video actual. En B3 la
intención 31 es preparada y LaunchVodStream se invoca explícitamente, sin
disparar el Timer. No se acredita alcanzabilidad nativa ni se decide
restauración de seek. OnControlChanged incrementa generaciones y solicita
STOP, mientras RetireVodSelection puede retirar un propietario sin cambiar
generation.

Referencia de recepción: ``XPR-TSK-ASIS-R02-02``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Caracterización local integrada (coord-0036)
--------------------------------------------

OnVideoState conserva PLAYBACK_LOADING mientras existe una solicitud Bridge pendiente. Conserva PLAYBACK_FAILED si el puente rechazó la sesión o ya no hay contenido. Una nueva solicitud válida admite playing. El caso no identifica avisos tardíos tras instalar la URL nueva.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.

Contrato vigente de controles y Video retenido
----------------------------------------------

El corte ``8956b9d5`` conserva una sola sesión nativa bajo el propietario
de VideoPlayer en la biblioteca local del Modelo B. La app anfitriona
no mantiene un segundo renderer. ``BootstrapScene`` carga
``pkg:/lib/xupertv-lib.zip`` y activa ``XuperTVLib:LibraryRoot``;
la sesión de Video pertenece a la biblioteca, no al cargador. Las
secciones precedentes son
evidencia histórica de incrementos, no la especificación completa del
producto actual.

`VideoPlayer.xml <../../xupertv-lib/src/components/VideoPlayer/VideoPlayer.xml>`_
y `VodControlFocus.brs <../../xupertv-lib/src/components/VideoPlayer/VodControlFocus.brs>`_
contienen el overlay de pantalla completa. La primera fila admite
anterior (cuando existe episodio verificable), retroceso, pausa o
reproducción, avance y siguiente (cuando existe episodio verificable).
La segunda abre Audio, Subtítulos, Calidad y Opciones mediante los
contratos del menú. Las flechas cambian foco; OK vuelve a comprobar la
acción disponible. El intervalo de seek es una preferencia (15 segundos
por omisión), no una confirmación de movimiento.
El overlay se autooculta mediante un temporizador propietario durante
reproducción; la pausa conserva los controles. Atrás con overlay
visible primero lo descarta; los menús conservan su propio manejo.

`VodProgressPresentation.brs <../../xupertv-lib/src/components/VideoPlayer/vod/VodProgressPresentation.brs>`_
distingue el reloj del Video instalado del objetivo de un seek.
La barra representa avance y tiempo restante con duración disponible;
un dato desconocido no se presenta como duración confirmada. La burbuja
de seek es intención hasta observar llegada compatible. No hay una
medición independiente de cantidad de video descargado en esa barra;
el estado de buffering no equivale a un porcentaje de búfer. Un
buffering real o una recuperación acotada conservan sus controles de
estado, sin eludir errores de acceso o de formato.

`VodRetainedPause.brs <../../xupertv-lib/src/components/VideoPlayer/vod/VodRetainedPause.brs>`_
exige renderer, título, serie, ámbito, generación, intento y época
contextual vigentes antes de retener una sesión nativa. La solicitud
normal de pausa espera su confirmación; si el Video ya está pausado
y el estado está proyectado, no envía otro comando. Una intención
pendiente de reanudar bloquea esa admisión. No admite productores
Bridge, TS proxy o seek pendiente bajo este contrato de retención.
Home establece un plazo de tres segundos para la confirmación;
si no llega, usa la ruta de cierre existente (la lista de temporada
interrumpe su solicitud sin cerrar la reproducción). La pérdida de
propiedad o estado de pausa revoca la retención.

`VideoViewportLayout.brs <../../xupertv-lib/src/components/VideoPlayer/VideoViewportLayout.brs>`_
reduce el mismo nodo a la apertura de ficha ``[936,104,832,468]``,
sin cargar otra fuente ni cambiar sus pistas o posición. Al regresar
a pantalla completa restaura la geometría antes de reanudar
explícitamente. Una notificación antigua de modo no puede proyectar
otra geometría sobre el propietario actual. No se crea una miniatura
simulada ni un preview activo para una ficha nunca reproducida. La
conservación efectiva de cuadro, audio y subtítulos requiere Roku.

La ruta manual de episodio usa la reproducción directa sin pasar por
una ficha intermedia. Al final natural confirmado, el modo automático
inicia el sucesor identificado sin diálogo de autorización; ausencia de
preferencia y modo histórico de preguntar se interpretan como
automático. Desactivar explícitamente esa preferencia se conserva.
Un cambio de temporada pendiente sigue sujeto a identidad, plazo y
cancelación; no se inventa un siguiente episodio.

Las preferencias duraderas de pistas pertenecen a
`WatchProgressStore.brs <../../xupertv-lib/src/source/WatchPersistence/WatchProgressStore.brs>`_
y `VodWatchProgress.brs <../../xupertv-lib/src/components/VideoPlayer/vod/VodWatchProgress.brs>`_.
Conservan idiomas confirmados y, para subtítulos, la opción desactivada
cuando existe prueba del propietario correspondiente; no guardan URL
ni identificador temporal de pista. La restauración de idioma nativo
sólo solicita una coincidencia única del inventario actual y mantiene
la prioridad manual y las restricciones del modo global de subtítulos.
No acredita audibilidad, visibilidad ni disponibilidad de todas las
pistas en otra variante.

Verificación dirigida: ``run_vod_control_focus.mjs``,
``run_vod_resume_osd.mjs``, ``run_vod_retained_pause.mjs``,
``run_retained_viewport_lifecycle.mjs``,
``run_vod_episode_navigation.mjs`` y
``run_vod_watch_progress.mjs`` en ``build/roku-only/node/``.
Son pruebas de fuente sobre callbacks y dobles de transporte; se
requieren adicionalmente aceptación física de composición, manejo de
mando, seek observado, reproducción, continuidad y pistas efectivas.


Propiedad del reloj, búfer y pistas externas
-------------------------------------------

En ``8956b9d5`` la barra de progreso es una proyección del reloj
admitido del Video. El estado de carga y recuperación es independiente:
no se proyecta un porcentaje de búfer inferido de la posición ni de la
duración. La representación de búfer cuantitativo queda condicionada a
una magnitud real y verificable que entregue el renderer vigente. No se
promete lectura de bytes descargados, rangos ni tiempo de reserva por
el mero estado ``buffering``.

* ``UpdateVodProgress`` valida posición numérica, fuente instalada y
  estado no terminal. Muestra ``--:--`` si falta una magnitud admitida;
  el restante se calcula desde posición y duración, no desde el búfer.
  ``SyncVodDurationFromVideo`` sólo adopta una duración positiva del
  Video instalado en playing/paused y descarta la duración previa no
  confirmada. Estos datos no garantizan decodificación física.
* La burbuja de seek permanece separada del reloj. Su retiro por llegada
  requiere generación e intento actuales, posición dentro de dos
  segundos del objetivo y movimiento en la dirección solicitada.
  Decidir persistencia o recuperación no es lo mismo que retirar la
  burbuja: los controles de ``OnPosition`` comprueban llegada,
  avance posterior, plazos y propietario antes de acreditar continuidad.
  Una orden enviada o un callback durante buffering no acredita avance
  real ni renueva por sí solo la recuperación.
* `CaptionTrackSelection.brs <../../xupertv-lib/src/components/VideoPlayer/subtitles/CaptionTrackSelection.brs>`_
  distingue pista nativa, externa SRT y apagado. Una selección externa
  exige índice entero válido y coincidencia de la URI con el inventario
  del título vigente. Una pista nativa requiere identificador único en
  el inventario actual. Ninguna solicitud basta para afirmar visibilidad.
* `ApplicationSubtitles.brs <../../xupertv-lib/src/components/VideoPlayer/subtitles/ApplicationSubtitles.brs>`_
  retira el observador de la tarea anterior y solicita STOP; el resultado
  sólo puede proceder del nodo dueño, y se rechazan estados terminales
  y resultados no admitidos. Distingue descarga pendiente, cues listas,
  vacío, fallo de red o acceso y otros errores. El caché temporal usa URI
  exacta sensible a mayúsculas, caducidad de 120 segundos y límites
  lógicos (cuatro entradas, 8192 cues y 262144 unidades de texto).
  No son mediciones de memoria física. El cambio de título retira esa
  selección y limpia el caché; una etiqueta de idioma no sustituye la
  identidad de pista. Las preferencias duraderas no guardan URI.

El diseño objetivo conserva las fronteras de propiedad, sin introducir
otro reproductor ni depender de Bridge para fuentes compatibles. Las
pruebas ``run_vod_seek_intent.mjs``, ``run_caption_seek_clock.mjs``,
``run_subtitle_lifecycle.mjs`` y ``run_buffer_notice.mjs`` caracterizan
estado y callbacks de funciones reales con dobles. La llegada física del
seek, continuidad audible, visibilidad, tamaño/retardo y sincronía de
subtítulos, cantidad efectiva de búfer y recuperación en red y dispositivo
siguen pendientes de cualificación independiente. No se alteran los
registros históricos precedentes ni se concede otra admisión de laboratorio.
