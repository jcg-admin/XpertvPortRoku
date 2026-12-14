Conciliación de X01 y hallazgos F01–F02
=====================================

Referencia: XPR-X01-0001 1.0.0 de coord-0003 y propuesta W02
XPR-X01-PROPOSAL-0001 0.1.0, recuperada de W02 inc-0002. Las identidades
se encuentran en ``intake.json``. El binding no está adjudicado. Esta es una
respuesta técnica para W02 y Coordinación, no un protocolo implementado.

La propuesta W02 conserva POST /session, propone POST /cancel, declara
protocolVersion, clientInstanceId, requestId, requestDeadline y SID opcional,
y eco de requestId. Aceptar conceptualmente la correlación y la cancelación
dirigida; no aprobar todavía rutas, campos ni códigos HTTP. Deben acordarse:

* Identidad estable: servidor/instancia normalizados, identidad autorizada
  del cliente y requestId opaco no reutilizable. El orden es un atributo
  inmutable, no parte de la clave. Una repetición con otro orden, payload o
  SID no puede reservar productor ni avanzar el fence.
* Ordenamiento: W02 propone reservar generación bajo procLock al admitir.
  Una generación asignada solo al recibir la solicitud no permite determinar
  que A fue emitida antes de B si A llega después. Se necesita un fence
  autorizado antes de la admisión (o mecanismo equivalente) y una regla
  de comparación y persistencia. No confiar en un contador local no ligado
  a una sesión autorizada. Solicitar propuesta concreta de W02.
* Propiedad F02: acordar si el productor es único por servidor, por cliente
  autorizado o por otro dominio. Si es único por servidor, definir quién
  puede reemplazar al propietario, cómo se arbitra el fence en ese dominio
  y qué respuesta recibe un tercero. Si es por cliente, la clave del activo,
  sus recursos y su fence deben corresponder al mismo dominio. No asumir
  aislamiento por cliente ni autorizar sustitución transversal por defecto.
* El plazo de admisión no es la vigencia del productor ni el horizonte de
  tombstones. Acordar clocks, reinicio del servidor, protección de replay,
  capacidad y expiración; no imponer límite arbitrario de reproducción.
* Negociar capacidad antes de usar el binding nuevo; no enviar credenciales
  a otro host ni recurrir a stop global. Especificar autenticación, respuesta
  de cancelación perdida, retry idempotente y distinción entre conflicto de
  identidad, expiración, no autorizado y capacidad agotada. Preservar 409/503
  históricos y parada SID explícitamente autorizada.

Escenarios adjudicados y observables pendientes
-----------------------------------------------

* S01: barrera antes de admisión; cancelar y liberar barrera; cero productores
  para la identidad retirada. Repetir con orden alterado (F01).
* S02: barrera después de publicación y antes de enviar la respuesta;
  cancelar por requestId y observar retiro del hijo y directorio correctos.
* S03: entregar respuesta de nodo/generación/request retirados; no ligar SID
  al cliente actual; cancelación dirigida al origen capturado.
* S04: cambiar A por B antes de liberar respuesta antigua; observar que B
  permanece vigente y no recibe credenciales/cancelación de A.
* S05: admitir B antes de entregar A demorada; demostrar que el fence
  autorizado rechaza A y que el productor/SID de B se conserva. Repetir
  con cliente diferente según la política adjudicada (F02).
* S06: duplicar cancelación antes y después del retiro; efectos únicos y
  ninguna mutación de una sesión sucesora o ajena.
* S07: enviar SID correspondiente y SID ajeno con requestId conocido;
  únicamente la pareja autorizada puede retirar el productor.
* S08: vencer admisión, lease y protección de replay separadamente; reiniciar
  servidor bajo política acordada; comprobar recursos y rechazo de replay.

F01 se corrigió exclusivamente en el oráculo Python existente de inc-0002;
se conserva el original por su commit y se preservan sus logs. Los tres RED
se vuelven GREEN; el tercero caracteriza un avance ilícito del fence por
cancelación con orden alterado. El oráculo presupone orden ya autorizado.
No acredita autenticación, persistencia, carreras, C# o red. F02 conserva
la observación de reemplazo entre clientes sin aprobar ese comportamiento.
Los ocho escenarios deben ejecutarse sobre el cliente y servidor reales
con barreras deterministas y observación de recursos por W03, tras acuerdo
expreso de Coordinación. No se enviaron mensajes directamente a otros chats.
