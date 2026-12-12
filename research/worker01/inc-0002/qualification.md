# Cualificación dirigida — worker-01-inc-0002

Padre local: `92bef37282efdd8d28056841572206a8687f32d5`. Contrato original
emitido por Dirección. Recepción provisional de coord-0002, no integración
canónica. No se altera código productivo ni evidencias de inc-0001.

## R02 / X01 — contrato candidato (no aprobado)

`TryStartVodViaBridge` retira la selección y crea BridgeTask con generación,
host y payload, pero sin identificador de solicitud conocido por el servidor.
`OnBridgeSessionResult` comprueba nodo y generación antes de guardar SID.
`RetireVodSelection` solicita STOP a la tarea y solo llama StopPcBridge con
SID. `OnControlChanged` conserva la nueva guarda de SID. `StopPcBridge`
conserva el contrato histórico: sin SID, BridgeTask envía /stop sin cabecera
X-XuperTV-Sid; con SID, la incluye. `RunBridgeTask` espera hasta 18 segundos
por /session y cancela la transferencia al expirar. Cancelar la transferencia
no prueba que el servidor haya cancelado la creación o el productor.

Propuesta semántica, no nombres de endpoints ni cambios C#:

- Identidad inmutable de solicitud ligada a autoridad normalizada del host,
  identidad de cliente autenticada o capacidad equivalente y ámbito de productor.
- Asociación atómica de solicitud, productor y SID; cancelación idempotente
  antes y después de la asociación. La cancelación previa debe dejar una marca
  que impida crear un productor tardío.
- El SID no puede identificarse únicamente por el valor de una generación
  local. Se necesita un mecanismo de orden/fencing para que una solicitud
  anterior demorada no sustituya a una sucesora ya admitida. El modelo usa un
  entero creciente por host/cliente exclusivamente como oráculo, no como
  protocolo autorizado; reinicio de cliente, concurrencia entre clientes,
  identidad de instancia del servidor, autenticación y retención de marcas
  requieren diseño conjunto. Una orden no autenticada no es autoridad.
- La expiración de un recurso no permite reutilizar la identidad de una
  solicitud mientras pueda llegar una repetición. Retención y expiración de
  marcas deben acordarse con el servidor; no se fija un TTL arbitrario.
- El cliente rechaza resultados de nodos/generaciones/solicitudes retirados;
  el servidor garantiza que cancelar un predecesor no mata a su sucesor.
- Mantener compatibilidad histórica y determinar con W02 el comportamiento
  explícito de /stop sin SID. No se adopta una API nueva.

Siete pruebas del modelo secuencial: cancelación previa; aceptación previa a
respuesta; repetición y sucesor; aislamiento por host/cliente; retry y
expiración; predecesor demorado; filtro de respuesta por identidad/generación.
No demuestra atomicidad real, ejecución C#, concurrencia, autenticación ni
liberación de FFmpeg. El arnés `research/worker01/bridge_runtime.py` permanece
intacto. X02 bloquea RED–GREEN del callback real. Próxima ejecución: usar los
mismos bytes del arnés en checkout baseline y candidato; incluir aserciones
sobre efectos de StopPcBridge, nodo, SID, host y generación. No reclasificar
los resultados estáticos previos como simulación.

## R01 — señales de identidad HLS

RFC 8216, secciones 4.3.2.6, 4.3.3.2, 4.3.3.3 y 6.2.2:
https://www.rfc-editor.org/rfc/rfc8216.html . Los números de secuencia,
discontinuidades y fechas de programa describen segmentos o su mapeo temporal;
no son una identidad de instancia de productor. ETag de un manifiesto cambia
al actualizar la ventana y no acredita por sí mismo reinicio. Una generación
local permite descartar solicitudes retiradas, no identifica reinicio de
mismo origen. El manifiesto `68d2f.brs` no consume una epoch explícita de
productor. Propuesta: identidad ordenable de instancia, vinculada al origen,
con autenticidad, no reutilización y política de rechazo de respuesta anterior.
No se presupone disponibilidad para orígenes externos ni un mecanismo nuevo
acordado. Seis subcasos de un modelo independiente: epoch anterior, mayor,
igual, generación retirada, origen distinto y señal ausente. Si falta señal,
resultado desconocido; se preserva el ensamblador y evidencia anterior.

## R03 — transporte y recursos

Regeneración exacta del fixture histórico: SHA-256
`ef1e736c0642685fc2149a3b5b49f19a34d90ffdc813554f972a5cbed8566366`,
61 paquetes de 188 bytes. Validación independiente de CRC MPEG-2 de PAT y PMT.
Pruebas de transporte real: socketpair con fragmentos de escritura de 17 bytes,
lecturas hasta 113, comparación exacta de bytes y EOF; socket no bloqueante
con buffer acotado, EWOULDBLOCK y drenaje al cerrar; TCP loopback con listener,
reemplazo controlado de cliente, EOF de ambos. No son TsAudioProxy ni Roku.
En la fuente `RunTsProxy` cierra el cliente servido y el listener en salida;
`ServeClient` cierra upstream en error, redirección, HEAD y fin de streaming;
`PendingProxyClient` cierra solicitudes inválidas; falta verificar todas las
rutas durante STOP, DNS, Connect y reemplazo, además de Range, PMT/PAT y
backpressure con los arneses reales. No se concluye ausencia de fugas.

## R04 — validadores, duración y temporales

RFC 9110, secciones 8.8.3, 13.1.5, 14 y 15.3.7:
https://www.rfc-editor.org/rfc/rfc9110.html . If-Range con ETag fuerte permite
obtener un rango de la representación que coincide; ante discrepancia un
servidor conforme ignora Range y puede enviar 200. No basta tamaño/PID.
`ReadVodRange` exige 206 y valida Content-Range/longitud, pero devuelve solo
`total` y `data`. `RunVodDur` compara totales, no identidad de representación.
`FetchVodRange` borra el temporal después de ReadVodRange; no se probó el
comportamiento de DeleteFile ni de terminación de Task en Roku.

Pruebas HTTP con servidor local real y bytes sintéticos: 206 con validador
fuerte; 200 ante cambio de entidad del mismo tamaño; 206 no conforme con
ETag distinto; ausencia/validator débil; Content-Range inconsistente y
truncamiento. El cliente de laboratorio rechaza esos casos. Dos pruebas de
modelo adicional: total inconsistente, cancelación, PTS decreciente y limpieza
de temporal en excepción Python. No equivalen a ReadVodRange, PTS parser ni
limpieza nativa. Un ETag fuerte identifica representación, no demuestra
continuidad temporal entre muestras. Disposición propuesta: si faltan identidad,
longitud válida o PTS coherente, duración desconocida; con identidad y muestras
coherentes, estimación no cualificada hasta acreditar continuidad; incluso con
continuidad, estimación, no duración exacta. No aplicar cambio productivo sin
RED–GREEN real; determinar compatibilidad de fuentes sin validadores.

## R05 — identidad de notificaciones

`OnAvailableAudioTracks` recibe un evento, pero consulta el estado actual de
`m.video` y no usa identidad de contenido del evento. `AutoSelectSpanishAudio`
protege `manualAudioSet` y `autoAudioPicked`; `OnPosition` también invoca la
selección. Modelo independiente: notificación anterior rechazada, elección
manual conservada, notificación vigente seleccionable. No se demuestra cómo
SceneGraph entrega eventos en cola ni si la lista actual pertenece al nuevo
contenido; esto requiere runtime. Próximos casos: cambio de variante, selección
manual antes/durante sustitución, retorno directo y eventos de tareas retiradas;
probar mediante `research/player_integration.py` y `research/selector.py`, y
separar continuidad audible/sincronía como pruebas físicas no autorizadas.

## Quality Gates y dependencias

- QG01: identidades de contrato, autoridad, padre y continuidad verificadas.
- QG02: comprobar alcance y recuperación diferencial después de commit.
- QG03: 19 pruebas dirigidas nuevas (modelos y transporte local); R02 ejecutable
  real pendiente. Python 3.13.5 se usa solo para pruebas independientes stdlib,
  no reemplaza el Python 3.12 del proyecto.
- QG04: X01 no integrado: W02 debe acordar y ejecutar casos contra puente real.
- QG05: regresiones BrightScript pendientes X02 (W03); no repetir instalación.
- QG06: corresponde a coordinación integrar y recuperar revisión activa.
- QG07: sin cualificación integral ni pruebas físicas.

X03/coordinación: adjudicar futuros prefijos y contrato X01; se usa únicamente
`research/worker01/` autorizado por Dirección. El informe de W03 inc-0001
localizado no contiene artefacto de instalación verificable; se recuperó la
solicitud X02 del coordinador, no una instalación. No se cambió el padre local.
