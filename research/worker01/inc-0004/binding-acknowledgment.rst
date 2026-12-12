Conformidad técnica XPR-X01-0001 1.1.0
======================================

W01 reconoce el binding adjudicado XPR-X01-BINDING-0001 como único
candidato para verificación dirigida; no propone un protocolo alternativo.
La conformidad es semántica y condicionada al RED real, a X02 y a la
calificación del canal autenticado. No es aprobación de despliegue.
SHA-256: ``1d1561406316cb88ffef5f0923e8222a856a39f82b9578ffb752e65ae0d8f20c``.

Se aceptan F01–F04: identidad opaca estable, un dueño exclusivo por
instancia real, ledger por epoch con capacidad cerrada, secuencia de
intención asignada antes del despacho y fence del servidor antes de admitir.
Se aceptan 60 s de aceptación, lease 90 s/renovación 30 s y capacidad 4096
solo como perfil de cualificación adjudicado, no límites de reproducción.
La hora monotónica del servidor no se compara con el reloj local como
si ambos compartieran origen. No se reemite una intención retirada.

Incompatibilidades observadas en la fuente vigente
-------------------------------------------------

C01 — ``components/Tasks/BridgeTask.brs:10–17``: admite host sin esquema
como HTTP y crea roUrlTransfer sin acreditar principal, servidor ni epoch.
``source/19d6e.brs:222–225`` elimina ambos esquemas al guardar el host.
``components/41e70.brs:177–178`` usa BridgeTask para ping de configuración.
El cambio afecta fuentes de solo lectura fuera de Ownership W01: solicitar
adjudicación de configuración de endpoint/enrollment y cualificación de
TLS/autorización, identidad canónica y redirecciones. No enviar credenciales
al nuevo host; no habilitar versión 1 por recibir un ping legado.

C02 — ``components/5ac93.brs:787–822`` crea directamente una tarea session
con generación local y payload legado. No asigna intención estable ni
secuencia antes del despacho; no hay fase /x01/intent ni ticket/fence.
W01 requiere captura inmutable del contexto de intención y endpoint,
antes de toda operación asíncrona. W02 debe confirmar representación exacta
de enteros admitidos, canonicalización RFC 8785 subset y vectores comunes
SHA-256. No reutilizar FormatJson como canonicalizador sin cualificación.

C03 — ``BridgeTask.brs`` rama ping conserva encoder/ip y descarta campos
aditivos; rama session exige HTTP 200, data.ok y playUrl, y descarta
protocolVersion/serverEpoch/requestId. La respuesta adjudicada enumera
status, no ok; 202 pending no equivale a fallo terminal. Pedir a W02 y
Coordinación aclaración del vocabulario exacto de status, coexistencia con
ok legado y vectores de codificación/decodificación. No inventar valores
ni agregar un campo obligatorio unilateralmente.

C04 — ``5ac93.brs:824–847`` filtra nodo y generación, no requestId, epoch,
versión ni SID no vacío. El adaptador debe entregar contexto capturado y
correlacionado; el playUrl debe someterse a política de destino aprobada.
No asumir que un resultado tardío equivale a cancelación de servidor.
El arnés prueba el callback actual con envoltura local ok, campos de
correlación sintéticos y spies. No afirma que sean respuestas reales v1.

C05 — ``5ac93.brs:769–785,848–862,2005–2045`` retira la tarea y usa SID
cuando está disponible; StopPcBridge puede recurrir a host configurado
si falta el capturado. Se preserva la guarda R02. La cancelación v1 debe
retener el contexto del ticket hasta disposición, incluso si el evento
llega tras retirar el nodo: antes de issue suprimir issue/start; después
cancelar por ticket en endpoint capturado; no global stop. Si issue pierde
la respuesta antes de start, no admitir productor; acordar con W02 la
recuperación de ticket mediante replay exacto y la política de retiro.
No confundir pérdida de respuesta o desconexión con cancelación.

C06 — BridgeTask.xml define solo generation/action/bridgeHost/payload/result;
no existe renovación ni gestión explícita del lease. Requiere cualificar
el temporizador y retiro de renew al cambiar host/generación; 403/409 no
renuevan el dueño. Confirmar con W02 el significado de leaseRemainingSeconds
y tratamiento de 503/reintentos sin extender deadline ni cambiar identidad.

C07 — F02: se reconoce dueño exclusivo por instancia (no por host ni
cliente independiente). W01 no decide transferencia de operador ni
intenta sustituir al dueño extranjero. F03: no reemitir tickets antiguos
tras cambio de epoch; la persistencia y recuperación de procesos quedan
bajo W02. El cliente debe distinguir cambio de servidor y re-enrollment.

Condición de implementación: brs/bsc originales y verificados, smoke tests,
RED discriminante del callback y posterior prueba del binding con W02.
Las cuestiones de representación y aprovisionamiento son requisitos de
integración, no una solicitud para crear un segundo binding. Solicitar
adjudicación de cualquier extensión o cambio de Ownership. No se modifican
las fuentes productivas ni se habilita tráfico real.
