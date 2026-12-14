Mapear propiedad y ciclo del transporte TS
==========================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R03-01.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

TS-01
~~~~~

RunTsProxy sólo admite origen http://, crea listener en loopback y publica
ruta con generation/UUID; ValidProxyRequest exige HEAD/GET, versión y ruta
exacta. PendingProxyClient entrega sucesor válido o cierra el candidato
rechazado. ServeClient posee el socket upstream durante la operación.

Límite: La ruta limita solicitudes reconocidas, no prueba autenticación,
entrega ni disponibilidad.

Siguiente control: Cualificar vida real del socket y transferencia de
responsabilidad.

TS-02
~~~~~

En P5, el ciclo cierra cliente atendido, procesa sucesor si continúa y
cierra listener al salir. Si se inyecta stop al retornar sucesor, no se
registra cierre explícito de éste en el fragmento. P4 distingue sustitución
y fallo parcial pese a sendFailed igual.

Límite: Dobles de retorno y sockets; F09 no demuestra fuga nativa.

Siguiente control: Registrar propietario y estado de cada recurso en ensayo
nativo autorizado.

TS-03
~~~~~

StopTsProxy desobserva campos, establece stopReq/STOP y retira referencia
sin invalidar por sí solo inventario. P6 error vacío vigente registra
retiro, invalida inventario y PlayUrl directo; ready=false no hace lo mismo.

Límite: No se acredita causalidad de error ni confirmación STOP.

Siguiente control: Separar notificación, retiro y finalización en SEM-05.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - listener
     - RunTsProxy
     - cierre explícito en salida del ciclo; native pendiente
   * - cliente actual
     - RunTsProxy / ServeClient
     - cerrado tras retorno
   * - cliente sucesor
     - PendingProxyClient -> ServeClient -> ciclo
     - rechazado se cierra; válido puede quedar no atendido en P5
   * - origen
     - ServeClient
     - cierra en ramas visibles y tras StreamAndPatch
   * - Task
     - StopTsProxy
     - solicita stopReq/STOP; referencia retirada

Evidencia recuperable
----------------------

* TS-P4: ``research/worker01/inc-0018/p4/result.json``, RKU-04-P4.

* TS-P5: ``research/worker01/inc-0018/p5-p7/result.json``, P5; F09.

* TS-P6: ``research/worker01/inc-0018/p5-p7/result.json``, P6; F10.

* TS-OLD: ``research/worker01/inc-0017/qualification-results.json``, A1, P1/P2; F05/F06.

* TS-F15: ``research/worker01/inc-0019/result.json``, T6/A2; inventario retenido.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
