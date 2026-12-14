Confirmación dirigida ADD-0001 — Desktop Engineering
====================================================

Assignment XPR-W02-A0001. Referencia xpr-integrated-0006; padre local
worker-02-inc-0004. Conformidad condicionada para cualificación, sin cambio
al binding 1.1.0 ni habilitación de X01. Se preservan F01–F04, S01–S20,
D01–D05, 130 L5 y 34 L6. No se reejecuta la inspección histórica.

C02 — Conforme a la representación candidata
---------------------------------------------

Se acepta el subconjunto léxico estricto de startSec: token JSON entero
canónico 0..2147483647, sin signo, punto ni exponente. 1.0, 1e0 y -0 se
rechazan, incluso si representan un entero matemático válido. Esta es
una restricción del esquema propuesto, no una exigencia general de JCS.
La validación debe ocurrir sobre bytes UTF-8 estrictos, antes de perder
los tokens numéricos, claves duplicadas o sustitutos Unicode aislados.
Las seis claves del payload son exactas y sus tipos se validan antes de
calcular el digest; no incluir metadata, ticket ni fence. Rechazar
colisiones de nombre de cabecera por mapa antes de convertir a mapa
insensible a mayúsculas. V06 prueba únicamente orden UTF-16, no cabeceras.
No normalizar Unicode ni reordenar listas. SHA-256 en hex minúsculo.

En el Bridge integrado, HandleClient decodifica con Encoding.UTF8.GetString
(línea 463); HandleSession usa JavaScriptSerializer.Deserialize y
int.TryParse de ToString (líneas 488–500). Ninguno de estos pasos demuestra
validación léxica, rechazo de duplicados o UTF-8 estricto. En Roku CurPos
está declarado Integer y retorna video.position o cero (5ac93.brs,
líneas 1658–1662). No se acredita su conversión real; congelar una sola
conversión antes de issue, sin segunda conversión arbitraria. Si una
posición fraccionaria no satisface el esquema, caracterizar el origen y
conciliar la conversión explícita, no redondear silenciosamente en Bridge.
Se reprodujo el verificador original (V01–V15, tres relaciones, 22 pares)
y se añadieron LX-01–LX-13 como referencia separada. No se modificó el
corpus y no se acredita codec C# ni BrightScript.

C03 — Conforme a tabla y formas candidatas
-----------------------------------------

Se confirman los 22 pares del corpus; en renew 503 se acepta únicamente
la semántica transitoria candidata y sólo si Coordinación la confirma
como parte del perfil. El servidor debe decidir 503 antes de renovar
(no modificación del lease ni del sucesor). Timeout/pérdida de respuesta
no permite inferir si una renovación se procesó; nunca amplía el plazo
local. Hasta confirmación y pruebas no habilitar v1. En 202 pending se
omiten sid/playUrl/encoder, no se envían vacíos. No iniciar reproducción.
200 accepted debe ser actual, completo y correlacionado; por C06 tampoco
autoriza por sí solo la reproducción inicial. Repetición de pending o
accepted se asocia al mismo productor/SID, sin ampliar plazo de admisión.
Un issue retirado/expirado no se reemite: 409 para replay retirado; cancel
por ticket propio ya cancelado conserva 200 idempotente conforme al
ledger. Identidades ajenas no se confirman; 403 no autoriza retiro remoto.

Antes de que exista requestId, un error se vincula a la operación local
pendiente, su contexto inmutable y su origen autenticado. Omitir requestId
si no existe; no fabricarlo ni emplear valores de otra solicitud. Después
de emisión exigir epoch, versión, identidad y correlación de la operación
actual para disposiciones que afecten el contexto. Un cuerpo malformado,
no correlacionable o de origen no autenticado no permite extender lease,
confirmar cancelación ni mutar sucesor. No interpretar ok legacy como v1.
No incluir credenciales ni detalles sensibles en errores. El formato
exacto de errores anteriores a emisión sigue sujeto a adjudicación
conjunta; no se añade otro esquema por iniciativa unilateral.

W01–W14 se revisaron individualmente como ejemplos, no se ejecutó parser
productivo. W01 es aceptación correlacionada y aún requiere renew inicial.
El Bridge integrado sólo emite el cuerpo legacy ok en /session y no tiene
/x01/intent, /cancel ni /x01/renew. SendBytes construye el texto de estado
con un conjunto reducido de códigos (líneas 936–955); se requiere prueba
real de HTTP y cuerpo antes de confirmar interoperabilidad.

C06 — Viabilidad condicionada; sin modificación del accepted
------------------------------------------------------------

Acuerdo con el límite inicial desde el primer despacho real t0 de
/session, conservado para toda la intención inmutable y todos sus retries.
No usar el instante de recepción de accepted ni atribuirle 90 s frescos.
El servidor debe activar el lease inicial con publicación/propiedad bajo
procLock, en un instante no anterior a t0, y comprobar vencimiento antes
de aceptar, renovar o publicar. Replays no reinstalan el lease inicial.
El límite t0+90s-margin es conservador respecto a esa activación, no
prueba de que el productor siga vivo o no haya sido sustituido. Si accepted
llega fuera del límite, retirar localmente y reconciliar cancel dirigido.

Accepted actual dentro del límite inicia un renew inmediato autenticado,
con la misma identidad, ticket y SID. No reproducir antes de un 200 renewed
correlacionado con remanente positivo y plazo local todavía vigente. Un
renew pendiente por identidad; usar identificador local de operación y
contexto capturado (no campo nuevo del binding). El servidor debe comprobar
principal, epoch, ticket, SID, propiedad y expiración bajo el mismo dominio
que el productor; nunca revivir uno expirado. Renovación y cancelación
se linealizan bajo esa autoridad; sólo el productor dueño es retirado.

El remanente R se obtiene con floor(max(0, expiry-serverNow)) en segundos,
calculado de nuevo al preparar/serializar la respuesta, no desde el valor
cacheado del renew anterior. Tomar snapshot de propiedad y expiry bajo
control coherente; un retraso posterior no debe incrementar R. Para el
cliente, tr es el primer despacho monotónico del grupo de reintentos,
conservado incluso si un retry llega mucho después. Nuevo límite candidato:
tr+R-margin; remanente a recepción = max(0, límite-receipt). Rechazar si
se agotó el límite anterior o el nuevo es no positivo. Sólo el primer
resultado fresco y correlacionado consumido de un grupo puede establecer
un nuevo límite. No rebasar el límite con un retry, recepción, 503, timeout
o replay. El target de 30 s queda sujeto a ese límite. Si no hay espacio
para un retry seguro, retirar; no usar parada global.

Demostración condicional: el cálculo del remanente por floor no excede
la vigencia del servidor al serializar; el envío tr precede causalmente
ese instante. Anclar el remanente a tr descuenta el viaje completo, en
vez de sumar al plazo el tiempo de transporte/colas. La desigualdad exige
comparabilidad acotada de intervalos monotónicos (no de timestamps), sin
saltos ni suspensión no contabilizada. El margen debe cubrir deriva,
resolución, cuantización y retrasos de scheduling demostrados; no se fijó
valor numérico. Cualquier reloj/suspensión sin garantía invalida el contexto
local o exige cualificación antes de activar.

Reserva concreta C06: el requestId identifica la sesión, no la operación
de renovación. Un cuerpo renewed repetido puede tener exactamente los
mismos campos que uno nuevo; el cuerpo por sí solo no distingue ambos.
Se exige asociación verificable de callback/respuesta al envío local
específico, generación/epoch/origen, rechazo de operaciones consumidas,
una sola operación activa por identidad, TLS autenticado y respuesta
fresca del servidor sin cache de remanente. Si la capa de transporte no
permite esta correlación, o si el servidor sólo devuelve un remanente
cacheado, L04/L07 no se pueden acreditar con el esquema actual: remitir
corrección versionada a Coordinación y mantener v1 deshabilitado. No se
agrega un campo ni se cambia accepted unilateralmente.

En la fuente actual LaunchTranscode asigna activeFfmpeg, activeSid y
activeDir bajo procLock, líneas 647–665; HandleSession devuelve ok luego
de CanStart (líneas 552–560). No existe lease, su expiración ni renew.
CanStart emplea Stopwatch para presupuesto de arranque (15.5 s), no para
vigencia multimedia. KillActiveStream (786–815) separa recursos bajo lock
pero no implementa el ledger ni identidad autenticada adjudicados. La
atomicidad y remanente fresco son implementables bajo la arquitectura
adjudicada, no capacidades demostradas por la fuente vigente.

L01–L07 — viabilidad y frontera
--------------------------------

Los siete casos se vinculan al texto exacto de la disposición en
confirmation.json. Se requiere reloj monotónico controlable, barreras
entre admisión/publicación/serialización, transporte autenticado y
oráculo de estado del productor, SID, directorio y ledger. L04 requiere
además correlación real de callback/operación y rechazo de duplicados;
L07 debe conservar tr incluso con respuesta a retry válido. No son pruebas
funcionales ejecutadas; no se desarrolló otro modelo de sesión.

X03 y X02
---------

Conformes con canal HTTPS autenticado, enrollment autorizado, principal
vinculado al ticket, epoch y origen capturado; no inferir autorización
por Host o clientInstanceId, ni enviar credenciales a otro destino. El
contrato no acredita disponibilidad efectiva de TLS, credenciales, trust,
correlación de eventos o HLS protegido. Se conservan rutas reservadas.
X02 sigue bloqueado (dotnet no está disponible); no se intentó instalar
nuevamente bajo condiciones idénticas. No se ejecutó C#, no se activó X01,
no se cerraron F01–F04, no se promovieron métodos ni checkpoint canónico.
