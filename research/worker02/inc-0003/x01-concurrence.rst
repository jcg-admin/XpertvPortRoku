Conciliación X01: respuesta de Desktop Engineering
=================================================

Disposición: concurrencia semántica con XPR-X01-0001 v1.0.0 y las
aclaraciones de la propuesta 1.1.0 (no aprobación de wire). Respuesta
escrita para W01 y Coordinación, no modificación productiva. Se conserva
la propuesta W02 v0.1.0 como antecedente y se corrigen sus supuestos.

Dominio demostrado en fuente mantenible
---------------------------------------

``XuperTvBridge.cs`` es idéntico en el padre W02 y la revisión integrada.
En las líneas 41–57, BridgeForm contiene un único listener y un único
procLock, activeFfmpeg, activeSid, activeDir, sessionEpoch. StartServer
(217–236) escucha IPAddress.Any; AcceptLoop (259–272) deriva cada cliente
al mismo objeto. HandleClient (415–479) dirige /session, /stop, /hls y
/ping. No se observa autenticación de propietario en este despacho. Host
se utiliza para construir playUrl, no como credencial ni dominio del
productor. HandleSession (481–575) llama KillActiveStream sin SID antes
del sondeo. CanStart (577–583) compara sessionEpoch. LaunchTranscode
(585–700) asocia un único proceso/SID/directorio bajo el mismo lock y
revalida owner; KillActiveStream (782–819) detacha bajo lock y retira
fuera de él. /stop sin SID conserva parada global histórica; con SID
ajeno responde 409. HandleHlsFile conserva controles SID y 503.
No se infiere autorización legacy de la mera ausencia de comprobaciones.
El ámbito comprobado es una instancia BridgeForm, no todos los procesos
Windows ni una arquitectura multi-productor.

F01/F03: identidad separada de atributos
---------------------------------------

Concurrencia con W01: I=(namespace de instancia autenticada, principal
verificado/capacidad equivalente, requestId opaco). No incluir orden,
plazo, payload ni SID en I. La emisión autorizada vincula I a atributos
inmutables; un retry idéntico recupera disposición, no una nueva reserva.
Una alteración de orden, plazo o payload se rechaza sin mover fence.
Tombstone de cancelación previo a admisión se vincula a I. No revivir I
tras borrar tombstone: únicamente eliminar registro cuando el token
original ya no sea admisible y su época de emisión esté irrevocablemente
retirada. F03 reproduce el defecto del modelo al aceptar plazo cambiado
tras sweep. El modelo antiguo no es candidato a producción.

F02/F04: fencing previo a admisión
----------------------------------

Coincidencia con W01 inc-0003: la generación al recibir /session no
ordena solicitudes emitidas antes y recibidas después. Proponer emisión
previa de un permiso de admisión ligado a I, dominio, principal, epoch
servidor, orden monotónico y atributos inmutables. Emitir bajo autoridad
servidora, no confiar en un contador de cliente; conservar un high-water
por dominio real y revalidarlo bajo procLock al admitir y publicar.
La emisión por sí sola no detacha productor; una admisión autorizada más
nueva impide que una anterior pendiente se publique o retire al sucesor.
Si dos intenciones se emiten fuera de orden, el cliente debe serializar
la adquisición de permisos y descartar respuestas locales obsoletas;
Coordinación debe adjudicar cómo sincronizar esa adquisición, retries y
reanudación. No confundir orden de envío con orden de recepción.

Política propuesta: una ranura exclusiva por instancia efectiva; mismo
principal autorizado puede reemplazar con distinta I y permiso nuevo;
tercero denegado sin avance de fence ni mutación. Handoff explícito solo
si la política aprueba identidad, autorización del propietario y cambio
atómico. No adoptar ranuras múltiples. Mantener compatibilidad legacy
separada y expresamente autorizada; no otorgar a nuevas solicitudes la
facultad de stop global. La transición de instalaciones legacy sin
autenticación queda como decisión de Coordinación, no como aprobación
implícita. El registro y los productores deben compartir dominio.

Tiempo, reinicio y límites
--------------------------

Distinguir plazo de admisión autenticado, lease renovable del productor y
retención anti-replay. No usar requestDeadline como duración del medio.
Alternativa para adjudicación: epoch de arranque no reutilizable y
permisos autenticados con validez acotada; tras reinicio invalidar
permisos antiguos y no aceptar renovación de I, reconciliar productores
y temporales anteriores antes de abrir nueva admisión. Si se exige que
retries sobrevivan reinicio, persistir identidad/atributos/tombstone y
high-water de forma atómica antes de reconocer solicitudes. No afirmar
que esta persistencia o cleanup existe actualmente. Reloj, horizonte,
capacidad, política de lease y persistencia no tienen cifras aprobadas.
Al agotar capacidad, rechazar nuevas admisiones sin olvidar identidades
aún admisibles; no borrar tombstones por presión de memoria. Registrar
estado explícito de expiración y prueba de reinicio.

Binding y autorización pendientes
----------------------------------

Conservar propuestas POST /session y /cancel solo como insumo, SID y
409/503 vigentes. No se eligen endpoints nuevos ni códigos definitivos.
Negociación de capacidad verificable ligada a instancia autenticada;
campos candidatos: requestId, permiso de admisión, epoch, SID opcional,
identidad de instancia y versión. Eco de identidad y validación en W01
antes de ligar SID. No usar clientInstanceId como autenticación. El
mecanismo de credenciales/capacidad, transporte seguro, revocación,
replay y compatibilidad requieren decisión conjunta. Distinguir conflicto
409, falta de autorización, capacidad agotada 503 y cancelación
idempotente; exacta semántica pendiente. No fallback a parada global.
Solicitar respuesta de W01 y adjudicación de Coordinación antes de
modificar wire. El envío de este expediente no equivale a esa aprobación.

Pruebas y fronteras
-------------------

F01: tres fallas del modelo W01 histórico; tres pruebas pasan tras su
corrección, F02 es observación de sustitución transversal, no aprobación.
F03 y F04 reproducidos por el reproductor auténtico de Dirección. No se
alteraron los dos modelos ni se introdujo otra arquitectura experimental.
El arnés C# dirigido caracteriza pérdida de respuesta, orden de llegada,
capacidad ausente y parada SID; no simula una autorización inexistente ni
usa pérdida de respuesta como RED normativo. S01–S16 aún necesitan
implementación conjunta aprobada y pruebas de runtimes reales. El
fixture y los programas generados no constituyen equivalencia histórica
ni validación de Windows Forms.
