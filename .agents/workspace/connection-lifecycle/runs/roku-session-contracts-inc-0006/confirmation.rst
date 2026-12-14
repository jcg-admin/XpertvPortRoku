Confirmación dirigida C02/C03/C06
=================================

Se confirma la disposición de coord-0010 para cualificación, sin cambio
al binding XPR-X01-0001 1.1.0 ni ADD-0001. No se autoriza habilitación.
Se recuperó xpr-integrated-0008 (710 archivos) y se cotejaron nueve
preimágenes locales. El padre efectivo sigue siendo inc-0005.

C02 — Representación estricta
----------------------------

Conformidad con el subconjunto léxico adjudicado: startSec entero JSON
0..2147483647, sin signo negativo, decimal ni exponente. No es una
restricción general de RFC 8785. Se reprodujeron los 13 casos LX usando
el verificador original W02 en su checkout integrado, con el corpus
W01 intacto. Observación nueva: el verificador histórico W01 deserializa
-0 como 0 y lo admite; la forma original se pierde. Node demuestra
además la convergencia de 1, 1.0 y 1e0 después de parse/stringify. No
atribuir estos resultados a codecs de BrightScript o C#.

5ac93.brs: CurPos (1658–1662) declara retorno Integer, lee video.position,
devuelve 0 si invalid y en otro caso retorna p sin conversión explícita.
SwitchVodVariantByIndex (2546–2547) y ApplyAudioChoice (2577–2578) guardan
CurPos solo si es mayor a 3; TryStartVodViaBridge (803–819) toma ese valor
positivo o 0 y lo incluye en payload.startSec. BridgeTask (88–93) usa
FormatJson. No hay validación léxica previa ni canonicalizador JCS en
esta ruta. No se puede concluir truncamiento, redondeo, saturación ni
excepción a partir de la firma Integer. La coerción puede ocurrir antes
que el futuro codec vea el valor original. Preparar 13 observaciones de
CurPos real con valores sintéticos y capturar tipo, valor retornado y
startSec serializado; separarlas por proceso para detectar desbordamiento.
El arnés no recrea el nodo Video nativo. Se requiere cualificar también
el valor real de position y el comportamiento de ambos runtimes. No
adoptar ninguna conversión nueva ni cambiar CurPos compartido por
subtítulos/OSD sin decisión y TDD. Para v1 validar el valor original en
un único punto anterior a emisión del intent; si la conversión no se
justifica, rechazar la emisión, no redondear silenciosamente.

C03 — Estados y errores
----------------------

Conformidad. 503 durante renew es transitorio solo si el servidor decide
antes de renovar. 503, timeout y desconexión nunca extienden el límite
local; un timeout no demuestra la disposición remota. 202 pending omite
sid/playUrl/encoder y no reproduce. Antes de existir requestId, la
correlación requiere operación local pendiente, contexto inmutable y
origen autenticado; omitir el identificador inexistente. No fabricar
requestId ni mutar contexto por un error incompatible. Después de
emisión se requiere versión, epoch, identidad y operación vigente.

Incompatibilidad localizada: BridgeTask.brs (88–128) implementa session
legado, espera un roUrlEvent y acepta únicamente HTTP 200 con data.ok;
los resultados de error conservan generation y error, no identidad de
operación ni origen autenticado. El callback OnBridgeSessionResult
(824–846) comprueba nodo y generación, pero llama PlayUrl directamente
ante éxito legado. No acredita el bootstrap v1. Mantener X01 apagado.
No alterar respuestas legado ni modificar la guarda R02.

C06 — Correlación de transporte y vigencia
----------------------------------------

Conformidad condicionada a cualificación real, no confirmación de
viabilidad efectiva. BridgeTask (19–21) crea transferencia y puerto por
invocación; TryStartVodViaBridge (808–822) crea un nodo nuevo y observa
result; OnBridgeSessionResult comprueba IsSameNode del evento. Estos
puntos son candidatos para correlación local por nodo/transferencia,
pero BridgeTask.xml solo define generation/action/bridgeHost/payload/
result, con alwaysNotify=true. No existe renew, identidad de grupo o
intento, registro de consumo, ni vínculo verificado de roUrlEvent con
la transferencia. Reutilizar un nodo o únicamente generation/requestId
no permite distinguir dos operaciones de la misma identidad. Tampoco
se dispone de medición del reloj ni de la relación entre hilos Task y
callbacks SceneGraph. No afirmar que un puerto nuevo garantice por sí
solo que eventos encolados de nodos retirados desaparezcan.

Candidato de correlación LOCAL, no otro protocolo: un nodo/transferencia
por intento (sin reciclaje durante el contexto), registro del grupo y
contexto inmutable en el dueño, una sola renovación activa por identidad,
retener tr del primer despacho, comprobar identidad local del evento
antes de procesar cuerpo y consumir atómicamente el resultado válido.
Al retirar contexto invalidar registro antes de STOP/cancel; respuesta
vieja no se reasocia aunque el cuerpo sea idéntico. El tiempo del dueño
antes del despacho puede servir de límite anterior conservador solo si
se cualifica su monotonicidad y error. No fijar margen numérico.

Conservar t0 del primer /session para límite inicial t0+90s-margen; no
iniciar playback al recibir accepted. Solicitar renew inicial en contexto
vigente; solo 200 renewed autenticado, correlacionado, con remanente
fresco y límite positivo permite iniciar. Renovación posterior usa
tr+R-margen, jamás recepción ni instante de retry; rechazar si límite
anterior o nuevo agotado. No extender por errores. Confirmar frescura,
reloj, redondeo y orden de eventos con W02/W03 antes de habilitar.

L01–L07 se materializan como estímulos y observaciones de cualificación,
no como nuevo modelo de sesión. En L04 y L07 se reutiliza EXACTAMENTE
el mismo cuerpo UTF-8 de renewed bajo etiquetas locales distintas; el
hash idéntico no acredita identidad de operación. Se requieren barreras
sobre la implementación real y ambos órdenes de entrega en L07,
incluidas duplicación, grupo consumido y sucesor retirado. No se añade
campo al wire. No hay runtime cualificado; ninguna prueba L se declara
satisfactoria sobre producto. Los nueve casos originales y cuatro RED
candidatos siguen intactos y no ejecutados.

X03: P01/P02 permanecen propuestas; preimágenes verificadas, sin editar
source/19d6e.brs ni components/41e70.brs. X02: sin nuevos originales ni
runtimes cualificados; no repetir instalación. F01–F04, S01–S20 y
R01–R05 abiertos. No despliegue, tráfico HTTP v1, OTA, remoto ni N5.
