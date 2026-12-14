Conformidad de Desktop Engineering con XPR-X01-0001 v1.1.0
===========================================================

Se acepta el binding único adjudicado XPR-X01-BINDING-0001 para
cualificación dirigida. SHA-256:
``1d1561406316cb88ffef5f0923e8222a856a39f82b9578ffb752e65ae0d8f20c``.
Se conserva ``../inc-0003/x01-concurrence.rst`` como antecedente; su
reserva sobre la adopción de wire se resuelve por coord-0004, no por una
nueva propuesta. No se acredita conformidad de implementación.

F01–F04
-------

Conformes con identidad estable, atributos inmutables, emisión previa de
ticket, secuencia de intención antes del despacho, fencing del servidor y
una ranura exclusiva por instancia BridgeForm. La política adjudicada es
60 s de admisión, lease de 90 s renovable cada 30 s, ledger de 4096
registros por epoch, rechazo 503 sin expulsión y rotación drenada. Son
parámetros de cualificación, no duración máxima de reproducción. La
cancelación explícita o expiración retira exclusivamente el propietario;
la desconexión no equivale a cancelación. F01 sigue corregido únicamente
en el modelo W01; F02 caracterizado; F03/F04 reproducidos históricamente.

Conciliación con W01 inc-0004
-----------------------------

C01: conforme con negociación autenticada antes de anunciar v1. Las
fuentes vigentes escuchan IPAddress.Any y no acreditan principal ni
canal seguro. Requiere adjudicar enrollment, credenciales, TLS, endpoint
canónico y transición legacy. No activar en tráfico real.

C02: la fase /x01/intent, el ticket y el high-water previo a /session no
existen en el Bridge actual. Aceptar representación adjudicada UTF-8,
JSON canónico RFC 8785 subset y SHA-256. Quedan pendientes vectores
comunes para enteros, caracteres y claves duplicadas; no asumir que
FormatJson o JavaScriptSerializer producen representación canónica.

C03/C04: /session vigente devuelve ok y playUrl, no el conjunto de
correlación v1 ni 202 pending. Solicitar a Coordinación fijar vocabulario
exacto de status y coexistencia con ok legacy; el código actual no es
conforme. Respuestas deben validar epoch, requestId, versión y SID.

C05: /cancel con ticket no existe. Antes de issue el cliente suprime
start; si se pierde la respuesta de issue, sólo el replay exacto
recupera disposición; no aceptar nueva intención con deadline cambiado.
El ticket tardío se cancela en endpoint original. No usar /stop global.

C06: /x01/renew no existe; leaseRemainingSeconds es información relativa
al reloj monotónico del servidor, no un timestamp comparable con Roku.
403/409 no amplían lease. 503 no modifica dueño, fence ni deadline.
Probar reintentos sin ampliar lease por cliente no autorizado.

C07: se acepta el dominio exclusivo y transferencia autorizada; el
Bridge actual carece de ledger por epoch y reconciliación de hijos y
temporales en reinicio. No publicar nuevo productor mientras cleanup
previo sea inconcluso. No considerar Host o clientInstanceId credenciales.

El binding contiene estas reglas; las decisiones de representación y
credenciales pendientes no autorizan otro protocolo. Registrar aprobación
conjunta antes de modificar fuentes. S17–S20 se incorporan en la adenda.
El arnés histórico BR-LOSS/BR-OLD-ACCEPT caracteriza el protocolo anterior;
no es RED de v1. Falta SDK real y no se simulan rutas inexistentes.
