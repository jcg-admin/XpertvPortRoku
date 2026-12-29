Acuse del puente
================

D-04 · WS03, WS04, WS09, WS13 y WS14. En 69f16db, StopPcBridge
(5ac93.brs:709) crea una tarea sin observar su resultado. RunBridgeTask
(Tasks/BridgeTask.brs:53) devolvía éxito incluso al fallar el envío.
XuperTvBridge.cs:306–312 llama a KillActiveStream y responde con HTTP
200 y un objeto JSON con ok verdadero. Se corrigió el resultado de
la tarea. No se agregó una espera a la interfaz.

.. image:: diagrams/bridge.svg
   :alt: Vida del cierre y estados de confirmación

BR1. Con host configurado, enviar POST /stop una vez. Distinguir fallo de
envío, silencio, evento inesperado, error HTTP, rechazo y objeto incorrecto.
Cancelar la transferencia al vencer 1200 ms. Sin acuse no se sabe si el
servidor recibió la petición. Repetirla podría cerrar una sesión posterior
porque el puente usa una sesión activa global. No reintentar automáticamente.
El acuse tampoco acredita que haya terminado FFmpeg ni cierra el servidor.

Ejecutar python3 .agents/tools/bridge.py desde la raíz. El ensayo usa brs con
reloj y transporte sustituidos. Conserva generación, JSON, cancelación y
plazos. Incluye ping (2 s), session (18 s) y acción desconocida.
D-05 requiere observar el plazo del cliente y el proceso del servidor
durante cambios rápidos. No se ejercitó HTTP real ni el planificador.

.. literalinclude:: ../../research/runs/bridge.log


Observación documental XPR-TSK-ASIS-D02-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Separar desvinculación bajo procLock, terminación/Dispose fuera del lock, limpieza diferida y transporte HTTP. La respuesta retenida es resultado de una operación, no prueba de vigencia.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D02-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Identidad del encoder: oráculo de argumentos
--------------------------------------------

En la fuente Bridge coincidente con el baseline contractual, DetectEncoder sondea QSV, NVENC y AMF; LaunchTranscode selecciona h264_qsv, h264_nvenc o libx264. AMF reportado como intento exitoso puede corresponder a -c:v libx264. El Spike propuesto registra argumentos de cada intento, SID y respuesta HTTP; ping informa capacidad detectada y no el encoder efectivo de la sesión. El Spike no fue ejecutado.

Propuesta de ``XPR-TSK-ASIS-D03-03``, padre privado ``d5543471f4a00c3492477cdc50159e808310f761``.
No constituye aceptación ni cualificación nativa.


Cualificación aislada Desktop ASIS-0003 — D03
---------------------------------------------

La fuente privada coincide con el baseline. DetectEncoder prueba QSV, NVENC y AMF, con retorno
libx264. LaunchTranscode sólo contiene ramas explícitas QSV/NVENC; AMF produce el token libx264.
El campo JSON en ping y sesión se llama encoder (encoderName y enc son variables C#). El modelo
usa una fuente sintética y máximo dos intentos, no reproduce procesos, tiempo o hardware.
D03-F01-SPIKE continúa PREPARED_NOT_AUTHORIZED_NOT_EXECUTED.

Campaña sintética: control defectuoso 7/9; modelo 9/9. Evidencias pendientes de adjudicación en
``XPR-TSK-ASIS-D03-04``. No se atribuye equivalencia productiva ni nativa.


Migración aislada Desktop D03
-----------------------------

Se materializaron 64 renombres exactos R100 en laboratorio y se conservaron 1 rutas por el filtro auténtico. Los consumidores históricos se preservan por revisión; los cambios de localizador y de manifiesto son propuestas, no cierre funcional. Se reprodujeron 9 casos por modo sin alterar expectativas. bridge_audio_resources.json conserva identidad del piloto D02. El campo JSON encoder y las variables C# siguen diferenciados. Spike reservado.

Cualificación de consumidores D03
=================================

Se verificaron 65 rutas, 2 propuestas de consumidor y 75 controles puros.
Las propuestas no acreditan ejecución histórica ni autorización de retirada.

Cualificación dirigida de consumidores D03
==========================================

Se conservaron 65 rutas, con 3 expedientes de futura
adjudicación y 2 propuestas de consumidor verificadas.
Los stubs sintéticos no acreditan ejecución histórica, cierre dinámico ni
retirada autorizada. Se preservan las obligaciones y autoridades vigentes.

Tres expedientes conservan identidad y modo. Se proponen guardas de
resource_contract, build_recipe y stage_sdk. La dependencia del manifiesto
que no posee registro artifacts se conserva como propuesta de localizador.
D03-F01-SPIKE permanece reservado.

Disposición residual de localizadores Desktop
=============================================

Control ASIS-0007; unidad D03. Se revisaron 10 relaciones
residuales y 60 registros de manifiesto. No se ejecutaron consumidores
históricos, ni se autoriza retirada, admisión BLD07 o promoción.

* ``ACTIVE_DOCUMENT_LOCATOR_PROPOSED``: 1.
* ``COLOCATED_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 1.
* ``EXECUTABLE_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 1.
* ``EXPLICIT_IMPORT_LOCATOR_PROPOSED_RUNTIME_RESERVED``: 1.
* ``FROZEN_REFERENCE_PRESERVED``: 1.
* ``OUTPUT_EFFECT_RESERVED``: 1.
* ``QUALIFIED_GUARD_RUNTIME_RESERVED``: 3.
* ``RETAINED_POLICY_REFERENCE_VERIFIED``: 1.

Se propone resolver explícitamente los imports del sondeo de metadatos
Bridge; no se ejecuta. D03-F01-SPIKE permanece reservado.

Caracterización local dirigida CHARACTERIZATION-0004
----------------------------------------------------

La fuente candidata revalida época, SID y plazo antes de escribir
el éxito de sesión y después del encabezado. HLS correlaciona época
y propietario antes de cada escritura. No sostiene procLock durante I/O.
Si se observa revocación después del encabezado, se omite el cuerpo
y se cierra la conexión incompleta.

Persiste una ventana entre el control y la escritura en curso: no se
pueden retirar bytes aceptados por el transporte. El consumidor debe
rechazar respuestas incompletas y correlacionar vigencia. No se cambia
el protocolo. Los predicados y el escritor se ejecutaron en .NET 8;
las secuencias completas de sesión, STOP y HLS permanecen NOT_RUN net48.

Preparación y framing de segmentos HLS
--------------------------------------

El incremento independiente 69c89571b894ee37d3f00c7d91d430911af51397
verifica cada paquete TS de 188 bytes y su byte de sincronización
antes de declarar listo un segmento grande. Rechaza corrupción al
inicio, en medio o al final y una cola incompleta; la excepción
para un segmento corto exige una lista finita cerrada. RED: cuatro
fallos previstos; GREEN: 37/37 casos .NET 8 portables, y 38/38 con
un segmento sintético FFmpeg real de 37036 bytes. El framing
verificado no acredita decodificación del payload, WinForms, net48
nativo ni reproducción Roku.

El resultado es posterior a la congelación del corte productivo
a96de4d9 de LAB-0011; no forma parte de ese paquete ni altera
su admisión. Bridge permanece opcional.

Propiedad de lectura de playlists compartidas
-------------------------------------------

El incremento 12550b942d723ab09768192bd71fc8f3018b2e64 aplica la
comprobación de dueño tanto al leer la playlist para disponibilidad
como al entregarla por HLS. Una sesión retirada antes de abrir o
durante la lectura abandona el recurso; la vigente conserva los
bytes UTF-8 completos. El arnés de fragmentos productivos .NET 8
Linux con procfs obtuvo RED de cinco PASS y tres fallos esperados,
GREEN 8/8 y cero handles retenidos. No equivale a ejecución Windows
nativa, WinForms, producto PE ni reproducción en Roku.
Bridge continúa independiente y opcional.

Retiro de escaneo de disponibilidad
----------------------------------

La verificación completa de framing TS del segmento inicial se
acota además por propietario y plazo de sesión. La lectura por
bloques completos comprueba esos predicados antes de abrir, durante
el escaneo y antes de publicar disponibilidad; conserva el
rechazo de corrupción tardía y libera el archivo al retirarse
el productor. En 7c9dd931e957793375941c467aa67fd68730d888, RED
39 PASS/3 fallos previstos y GREEN 42/42 con archivos reales
.NET 8/Linux. No acredita Windows nativo, PE ni Installer.
Bridge permanece opcional y no satisface el criterio de autonomía.

Verificación adicional sólo del arnés: 39c4c926f748c0d9389369e7b39eb835f31908d6.
La base 081206b0 no compilaba por extracción obsoleta del plazo
(CS0103/CS0139); no se cuenta como un RED de comportamiento de
producción. Restituir el reloj controlado y contexto del bucle
permitió 16/16 pruebas portables, incluidas aceptación a 9ms
antes del plazo de 10ms y rechazo a 10ms sin inspección. No se
alteró la fuente productiva ni se ejecutó Windows nativo.
