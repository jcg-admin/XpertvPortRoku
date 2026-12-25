Vigencia de las lecturas concurrentes
=====================================

R-06 · CC18, CC19 y CC34. En 5650277 el puente comprobaba la sesión
antes de leer el archivo. Si se sustituía el productor durante la lectura
de disco, el cliente antiguo aún podía recibir HTTP 200 con material de
una sesión retirada. Además, ocho lecturas sin contenido de una lista
existente agotaban los reintentos y devolvían éxito con cuerpo vacío.
La diferencia se observó en la implementación mantenible.

Contrato de propiedad
----------------------

* HandleSession obtiene una generación al retirar el productor previo.
  LaunchTranscode registra bajo procLock proceso, SID y directorio. La
  notificación de salida modifica el estado sólo si el proceso sigue
  siendo el registrado. El sondeo usa la misma generación y presupuesto.
* El manejador de HLS conserva el SID y la ruta de la solicitud. Al
  terminar la lectura debe comprobar nuevamente que el par esté vigente
  bajo procLock antes de decidir la respuesta. Una sustitución produce
  404 y un archivo vigente sin contenido produce 503. El resultado 200
  requiere que haya bytes disponibles. No se acredita que un contenido
  no vacío sea un manifiesto completo.
* La decisión se toma al comprobar la propiedad. No se mantiene el
  candado durante el envío TCP. Todavía puede cambiar el propietario
  después de la decisión y antes de que el reproductor reciba los bytes.
  El ensayo no atribuye a la escritura en red atomicidad con la sesión.
* KillActiveStream con una generación anterior no puede retirar al nuevo
  productor. La variante sin propietario ordena un cierre global.
  En la base 5650277 la tarea de parada envía un objeto vacío. La
  generación de SceneGraph no identifica la sesión en ese POST. El
  contrato R-07 agrega correlación para sesiones con SID conocido.

Prueba discriminante
---------------------

Con :doc:`/engineering/toolchain`, Linux con /proc y FFmpeg en PATH, ejecutar::

   source build/env.sh
   python3 -B .agents/tools/session_race.py

El arnés extrae HandleClient, HandleHlsFile, KillActiveStream y las
rutinas de lectura y respuesta de cada revisión. Compila en .NET 8 y
conserva los sockets de bucle local, la E/S y el retiro reales. Reutiliza
los dobles de interfaz y de inicio de sesión de :doc:`/quality/experiments/lab`. Para aislar
el punto de decisión publica directamente la identidad del productor
en vez de invocar el formulario o usar la ruta de creación por HTTP.

Cada revisión utiliza siete procesos FFmpeg con tonos locales. Se
congela una copia de la primera lista y un segmento de cada productor.
Una barrera detiene a tres clientes por tipo justo después de leer.
En los ciclos pares se liberan las seis lecturas antes de retirar la
sesión. En los impares se retira primero la sesión y se registra un
productor nuevo. Se simula además un intento tardío de retiro con el
propietario anterior. Se exige que sobreviva el productor vigente,
que responda el segmento nuevo, que la URL anterior deje de servir
contenido y que desaparezcan el proceso y directorio retirados.

Los 18 controles vigentes conservaron 200. Los 18 resultados tardíos
cambiaron de 200 a 404. La lista vacía cambió de 200 a 503. Cada revisión
cerró 49 conexiones con longitud y fin de flujo comprobados. No se
infieren resultados de reproducción ni de recursos en Windows. El ensayo
termina con error ante desviaciones tanto de la evidencia anterior como
del comportamiento corregido.

.. literalinclude:: ../../research/runs/exec04/session.log
   :language: text

Matriz de comunicación y retiro
--------------------------------

Las referencias C01 a C06 remiten a :doc:`/architecture/transports`. En el puente
histórico, los tokens 06000009, 0600000a, 0600000b, 0600000e, 0600000f,
06000010 y 06000011 corresponden a aceptación, despacho, sesión, sondeo,
transcodificación, entrega HLS y retiro. Los tokens identifican sólo ese
ensamblado. Los resultados dinámicos anteriores prueban la fuente actual
y la base de Git, sin ejecutar el original histórico.

.. list-table::
   :header-rows: 1

   * - Mecanismo
     - Propietario y consumidor
     - Alta y estado
     - Retiro y límite
   * - C01 y C02 · HTTP saliente
     - Tareas de datos, versiones y sondeo del canal
     - Una transferencia por intento y eventos en puerto de mensajes
     - Expiración o respuesta por tarea. No se midió el pool de Roku.
   * - C03 · escucha y proxy de listas
     - RunProxy y VideoPlayer
     - La tarea acepta clientes. FetchManifest lee del origen.
     - ServeOne cierra cada cliente. Falta medir cierre de la escucha.
   * - C04 · subtítulos
     - RunSrt y observador de VideoPlayer
     - Transferencia y temporal asociados al contenido
     - Retirar observador, detener tarea y limpiar archivo son pasos distintos.
   * - C05 · HTTP de control
     - BridgeTask y servidor PC
     - Ping, solicitud de sesión y parada por transferencias independientes
     - Cancelación del cliente no acredita retiro remoto.
   * - C05 · escucha TCP
     - StartServer y AcceptLoop
     - Persiste entre sesiones. Escucha IPv4 en las interfaces del equipo.
     - StopServer o ShutdownAll detiene la escucha. No cierra por sí sola cada cliente.
   * - C05 · socket aceptado
     - HandleClient y petición de control o HLS
     - Una solicitud por conexión delegada al ThreadPool
     - Cliente y flujo en ámbitos using. R-06 comprueba EOF en ambas ramas.
   * - C05 · procesos y tuberías
     - Sesión del puente y FFmpeg
     - Sondeo temporal y transcodificación con salida de diagnóstico
     - Cancelación, salida o reemplazo. Ver :doc:`/architecture/pipes` para los descriptores del runtime.
   * - C05 · relay de medios
     - Productor FFmpeg y cliente HLS
     - FFmpeg consume la fuente y publica archivos por SID.
     - R-06 comprueba retiro de directorios. Eliminar bajo contención de Windows queda pendiente.
   * - C06 · descubrimiento y solicitudes
     - Instalador y dispositivo o servicio de versiones
     - UDP y TCP de descubrimiento, consulta HTTP, instalación y lanzamiento
     - Ámbitos de liberación y rutas de excepción en :doc:`/requirements/installer-contracts`.

En estos contratos no se identificó un túnel de propósito general. No se
midió el alcance real desde otras interfaces ni se contactaron servicios
de terceros. Una escucha persistente es independiente de una conexión
aceptada o de un proceso huérfano.

R-07 · Parada tardía entre conexiones
--------------------------------------

En 5650277 dos solicitudes de sesión iniciadas en la misma generación de
video compartían m.vodGen. OnBridgeSessionResult aceptaba una respuesta
del nodo sustituido. StopPcBridge consultaba de nuevo la configuración
de host y la orden no distinguía productores. Un cambio de preferencias
podía enviar esa orden al servidor equivocado.

El cliente exige que el nodo emisor sea la tarea de sesión vigente y
que la generación coincida. Guarda el host de la solicitud y el SID de
la respuesta. Al detener, invalida la tarea antes de despachar la orden
al host guardado. Si dispone de SID lo envía por la cabecera
X-XuperTV-Sid. El cuerpo sigue siendo el objeto vacío. El puente compara
la cabecera dentro del mismo candado que desvincula al productor. Una
orden dirigida a otro SID devuelve 409 antes de cambiar la generación,
el proceso o el directorio. El retiro del hijo se realiza fuera del
candado. Una orden vigente devuelve 200.

La parada sin SID conserva el alcance global por compatibilidad,
incluido el caso de una solicitud que aún no recibió la identidad.
Una orden global tardía puede afectar a otra sesión. Un puente antiguo
ignora la nueva cabecera. La protección requiere cliente y servidor
actualizados y transporte que conserve la cabecera. El ensayo no prueba
el orden de eventos de un televisor ni la interacción con un intermediario.

Desde la raíz, con las mismas dependencias y brs 0.45.0, ejecutar::

   python3 -B .agents/tools/session_stop.py

El control BrightScript simula nodos, eventos, preferencias y transporte.
Se entrega primero el resultado nuevo y después el anterior con el mismo
contador. Se compara URL de destino, SID y contenido elegido. El segundo
control envía sobre TCP local una cabecera atrasada, una vigente en la
revisión corregida y una orden global sobre otro productor. Se exige que
el PID actual continúe vivo ante el rechazo y que desaparezca junto con
su directorio tras una orden aplicable. Se comprueba la recepción de EOF.

.. literalinclude:: ../../research/runs/exec04/session_stop.log
   :language: text

Lectura parcial de solicitudes
-------------------------------

En la raíz con build/env.sh activo ejecutar python3 -B .agents/tools/partial_read.py.
El método de recepción se prueba sobre un flujo en memoria de un byte por
lectura. Dos controles positivos verifican fragmentación y cuerpo vacío.
En 5650277 se aceptaba el fin de flujo prematuro y se devolvía un arreglo
parcialmente rellenado con ceros. La corrección rechaza la solicitud
incompleta antes de despachar la operación. También comprueba el fin de
cabecera y la longitud dentro del intervalo existente. La conexión se
libera en el ámbito del cliente. No se implementa un servidor HTTP general.

.. literalinclude:: ../../research/runs/exec04/partial.log
   :language: text

Retención durante sustituciones repetidas
------------------------------------------

Con build/env.sh activo ejecutar python3 -B .agents/tools/turnover.py.
El ensayo prolonga R-06 a 72 cambios, alternando la publicación antes
y después de soltar seis lectores. Cada ocho cambios toma una muestra
con un productor vigente. Cuenta descriptores del arnés en /proc,
fuerza recolección para medir el montón y comprueba que sólo quede
un directorio de sesión. No mide la memoria agregada de los hijos.

Hubo 577 cierres y se retiraron los 73 productores y sus directorios.
Se observaron dos sockets en las nueve muestras. Desde el cambio 16
hasta el 72 se observaron 64 descriptores. El montón terminó en 2124 KiB
y el residente en 44500 KiB. Estas muestras no descartan crecimiento
en ejecuciones más largas ni predicen el costo de Windows Forms.

.. literalinclude:: ../../research/runs/exec04/turnover.log
   :language: text

Incremento Worker-02 inc-0001: respuesta anterior al SID
--------------------------------------------------------

La inspección de la base muestra que HandleSession publica activeSid y
llama a SendJson posteriormente. HandleClient cierra la conexión ante
excepciones, pero su catch no identifica ni retira al productor que quedó
sin acuse. El ensayo TCP local con un modelo independiente confirma que
el cliente puede perder la respuesta después de la aceptación. No prueba
la permanencia de FFmpeg en el puente C# real.

Se propone coordinar con Worker-01 una identidad de solicitud del cliente,
registrada antes de iniciar un productor, con cancelación identificada,
idempotencia y memoria acotada de cancelaciones anteriores a la creación.
El servidor debe verificar propiedad bajo procLock y no permitir que una
cancelación anterior retire al sucesor. Se conserva la parada por SID,
HTTP 409 y la parada global heredada para consumidores autorizados. No se
modificó la interfaz compartida. La propuesta y prueba de modelo están en
``research/worker02/pending_sid.puml`` y
``research/runs/worker02/inc-0001/bridge_session.json``.


Identidad del resultado y retiro en Roku — conciliación AS-IS
-------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

TryStartVodViaBridge captura el host y crea el Task con generation, action y
payload. RunBridgeTask devuelve generation y, cuando procede, SID y playUrl.
OnBridgeSessionResult cerca el nodo y la generación; no identifica cada
operación ni cada resultado. Un error vigente establece FAILED sin retirar
necesariamente el nodo o SID (F13). F11–F13 y F17 distinguen la aceptación
de una respuesta positiva de su vigencia posterior.

RetireVodSelection retira el propietario y solicita StopPcBridge si conoce
el SID. StopPcBridge conserva el host de sesión antes de limpiar el estado;
recurre a la configuración vigente si aquél falta. La cabecera SID de
BridgeTask sólo se agrega cuando existe. La ausencia de SID, el retiro local
y la terminación remota son condiciones diferentes. No se modifica el
protocolo ni se extrapolan los dos C# privados al baseline candidato.

Referencia de recepción: ``XPR-TSK-ASIS-R02-01``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Observación documental XPR-TSK-ASIS-D02-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

SEM-01/04/05: correlacionar identidad del resultado, vigencia del dueño y admisión de efecto. La ausencia de SID durante admisión no se resuelve por inferencia; mantener la conciliación con Worker-01.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D02-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Conciliación transversal SEM-01, SEM-04 y SEM-05
------------------------------------------------

Las entregas R02 y D02 distinguen la identidad del intento Roku, la
admisión Bridge, el propietario, el SID, la época y el transporte. Una
respuesta positiva retenida no acredita vigencia; la ausencia de SID
no identifica inequívocamente al productor remoto. El retiro lógico,
la escritura del resultado y la terminación física de recursos son
observaciones distintas. La prueba B3 de Roku incluye una inyección
explícita; no acredita causalidad nativa. Los dos lados se describen
contra sus revisiones respectivas. Esta conciliación es documental;
la decisión sobre protocolo, restauración de seek, admisión de efectos
y finalización queda pendiente de adjudicación transversal C02.


Conciliación residual XPR-TSK-ASIS-R02-03
-----------------------------------------

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R02-03``.

Las guardas de nodo/generación no cubren por sí solas identidad de operación, destino capturado, propiedad remota ni vigencia del evento playing. El retiro sin SID constituye un caso distinto de stop explícito. D02 se conserva contra su revisión privada; no se extrapola su C#.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Resultado positivo tardío (BR-01, BR-02, D02-F01, D02-F03, D02-F05, SEM-01, SEM-04)
     - B1 rechaza nodo o generación ajenos; B2 admite positivo posterior a error vigente; Desktop documenta HTTP 200 retenido y lectura antes/después de comprobación SID.
     - Registrar operación, propietario, generación, identidad del resultado y efecto admitido; separar llegada HTTP de callback y PlayUrl.
     - Dobles con cola de resultado positiva retenida, retiro A, B vigente o retirado; sin HTTP. No decidir deduplicación.
   * - Host cambiado después de captura (BR-01, BR-03, D02-F01, D02-F02, SEM-01, SEM-02)
     - TryStartVodViaBridge captura host; resultado vigente copia bridgeHost del nodo; StopPcBridge toma bridgeSessionHost o carga configuración si vacío.
     - Contrastar host capturado H1, configuración H2, destino del stop con SID conocido y sin host capturado.
     - Arnés con dos valores sintéticos H1/H2 y registro de destino sin red; no unificar SID entre hosts.
   * - Retiro antes de conocer SID (BR-03, BR-06, D02-F01, D02-F02, D02-F04, D02-F06, SEM-05)
     - RetireVodSelection solicita STOP local y sólo StopPcBridge si SID no vacío; Desktop caracteriza stop sin SID como potencial retiro del propietario vigente, no identidad.
     - Contabilizar STOP, llamada remota solicitada (cero en retiro sin SID), retiro local, confirmación remota separada.
     - Dobles de Task y registro de invocación; finalización remota requiere otro medio. No enviar stop sin SID como solución.
   * - Playing ajeno después de fallback (BR-04, BR-05, BR-06, D02-F03, SEM-01, SEM-02, SEM-04, SEM-05)
     - B3: positivo retirado no aumenta lanzamientos (2); playing ajeno inyectado consume seek 31; S1/S2 distinguen timer retirado.
     - Separar seek transferido, pendiente, escritura y confirmación; comprobar nodo que origina evento y efecto sobre video actual.
     - Propuesta: propietario nuevo, evento retenido y seek centinela, registrar escritura; no repetir B3 ni afirmar scheduler nativo.

Experimentos nuevos sólo propuestos, no ejecutados: host/retirada sin SID con dobles sin red, cola causal de resultados; B3 ya caracteriza la inyección playing.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.

Contratos residuales de correlación Desktop y Roku
--------------------------------------------------

Los cruces D02-F01–06 / BR-01–06 separan intento, generación, admisión, SID, época, dueño, resultado HTTP, efecto, retiro y finalización. La conciliación propone observaciones discriminantes de correlación, no cambios de protocolo. STOP sin SID no se identifica con retiro de un propietario. La transferencia de seek, el resultado y la aplicación de efecto requieren oráculos separados; se mantienen las diferencias de revisión Roku.

Propuesta de ``XPR-TSK-ASIS-D02-03``, padre privado ``d5543471f4a00c3492477cdc50159e808310f761``.
No constituye aceptación ni cualificación nativa.

Cualificación sintética residual R02-04
---------------------------------------

La cola de eventos del modelo distingue propietario, nodo, generación, operación y efecto. STOP usa H1 capturado frente a H2 vigente, recurre a H2 cuando H1 está vacío y no solicita destino si ambos faltan. Retiro sin SID no solicita operación remota. El resultado positivo retenido tras el retiro no se admite. El playing ajeno inyectado consume seek 31 sobre el video actual del modelo. SID y HTTP 200 por sí solos no discriminan vigencia.

SEM-01/SEM-05: requiere scheduler nativo, procedencia de playing, destino remoto y confirmación efectiva; no se decide restauración de seek.

El resultado corresponde únicamente al modelo sintético y sus oráculos.
No constituye aceptación funcional, ejecución nativa ni modificación de
interfaces o políticas. Los productos están pendientes de revisión.


Cualificación aislada Desktop ASIS-0003 — D02
---------------------------------------------

Se evaluaron familias de admisión sin SID, resultado retenido, host capturado, callback
ajeno/repetido, retiro sin SID, finalización y seek. Se añadieron controles de una sola
dimensión de identidad. El modelo exige procedencia para el efecto candidato; no afirma que la
implementación tenga esa guarda ni decide deduplicación o política de STOP. R02-03 y R05-03
conservan las diferencias de revisión e inventario.

Campaña sintética: control defectuoso 5/18; modelo 18/18. Evidencias pendientes de adjudicación
en ``XPR-TSK-ASIS-D02-04``. No se atribuye equivalencia productiva ni nativa.


Normalización y trazabilidad del modelo aislado
------------------------------------------------------

El sucesor distingue nodo vigente con generación vigente de nodo igual con generación anterior. Dos eventos playing ajenos sin seek pendiente no registran escritura. El clasificador por nodo sin generación falla en el modelo.

La regresión de casos históricos conserva sus expectativas, observaciones y
veredictos. Los nuevos casos corresponden a MODEL_ORACLE_ONLY. No acreditan
conformidad funcional, causalidad nativa ni una política aprobada.

Evidencia candidata: ``XPR-TSK-ASIS-R02-05`` (ASIS-0004),
``behavior_preservation.json`` y ``source_traceability.json`` en su
prefijo contractual.


Migración aislada Desktop D02
-----------------------------

Se materializaron 40 renombres exactos R100 en laboratorio y se conservaron 2 rutas por el filtro auténtico. Los consumidores históricos se preservan por revisión; los cambios de localizador y de manifiesto son propuestas, no cierre funcional. Se reprodujeron 18 casos por modo sin alterar expectativas. Se reprodujo el piloto de 21 rutas; reconcile.py y test_callback_preparation.py conservan impedimentos concretos de topología.

Cualificación de consumidores D02
=================================

Se verificaron 42 rutas, 3 propuestas de consumidor y 55 controles puros.
Las propuestas no acreditan ejecución histórica ni autorización de retirada.

Cualificación dirigida de consumidores D02
==========================================

Se conservaron 42 rutas, con 0 expedientes de futura
adjudicación y 3 propuestas de consumidor verificadas.
Los stubs sintéticos no acreditan ejecución histórica, cierre dinámico ni
retirada autorizada. Se preservan las obligaciones y autoridades vigentes.

Se verificaron 21 registros de merge históricos de esta unidad.
Las guardas candidatas comprueban el origen esperado de output_contract,
resource_contract, prepare_callbacks y prepare_listener. No se ejecutan
los consumidores ni se admite una fuente C# retenida.

Disposición residual de localizadores Desktop
=============================================

Control ASIS-0007; unidad D02. Se revisaron 38 relaciones
residuales y 21 registros de manifiesto. No se ejecutaron consumidores
históricos, ni se autoriza retirada, admisión BLD07 o promoción.

* ``ACTIVE_DOCUMENT_LOCATOR_PROPOSED``: 4.
* ``COLOCATED_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 4.
* ``FROZEN_PROVENANCE_COMMENT_PRESERVED``: 1.
* ``FROZEN_REFERENCE_PRESERVED``: 22.
* ``QUALIFIED_GUARD_RUNTIME_RESERVED``: 5.
* ``RETAINED_POLICY_REFERENCE_VERIFIED``: 2.

Localizadores candidatos (no sustituyen la procedencia congelada):

* ``research/runs/worker02/inc-0001/bridge_session.json``
  -> ``.agents/workspace/artifact-qualification/runs/desktop-baseline-inc-0001/bridge_session.json``.
* ``research/worker02/pending_sid.puml``
  -> ``.agents/workspace/bridge-decompilation/runs/desktop-historical-root/pending_sid.puml``.

La recuperación histórica conserva la revisión exacta del registro.
Los destinos requieren adjudicación de Coordinación antes de retirada.


Caracterización local integrada (coord-0036)
--------------------------------------------

El SID de la sesión retirada se usa sólo para su parada. El nodo Video puede emitir avisos antes de que la sesión sustituta entregue una URL. El reproductor los ignora en ese intervalo y preserva el rechazo terminal tras STOP.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.
