Conformidad técnica con ADD-0001
================================

Conforme a X01 1.1.0 y ADD-0001 como candidato único, sin habilitación
productiva. Los siete pronunciamientos siguientes son respuesta de W01,
no aprobación de W02 ni cambio de autoridad. Se verificó el pronunciamiento
anterior de W02 contra la huella del anexo. Se preservan F01–F04 y S01–S20.
La revisión xpr-integrated-0004 se identifica por el manifiesto recuperado;
solo se acreditan siete preimágenes, no su reconstrucción completa.

C01 — Acuerdo condicionado a X03
--------------------------------

La documentación de Roku confirma SetCertificatesFile, EnablePeerVerification
y EnableHostVerification en roUrlTransfer. Hay uso histórico de certificados
en otras tareas, no en BridgeTask. Esto acredita disponibilidad documental,
no confianza del endpoint, redirecciones seguras, enrollment, custodia de
credenciales ni HLS nativo. No desactivar verificaciones ni enviar secretos
por HTTP. No reutilizar la identidad de dispositivo como credencial de la
aplicación sin adjudicación. No se demostró que la plataforma permita
impedir toda redirección antes de transmitir cabeceras. X03 debe demostrarlo
o mantener X01 deshabilitado. Ver propuestas reservadas en este directorio.

C02 — Acuerdo de representación con cuestiones delimitadas
----------------------------------------------------------

La fuente CurPos declara Integer y devuelve video.position (o cero).
Los productores de pendingVodSeek son cero y los resultados de CurPos en
SwitchVodVariantByIndex y ApplyAudioChoice. La revisión estática no demuestra
el redondeo/truncamiento concreto al convertir video.position, pero no se
justifica añadir una segunda conversión arbitraria de startSec. Verificar
0, 3, 4, fracciones del origen, INT32_MAX y límites del runtime; congelar
el entero resultante una vez antes de issue. W02 debe confirmar si tokens
numéricos 1.0/1e0 con valor matemático entero son admitidos o rechazados;
no confundir esa cuestión léxica con el rechazo obligatorio de 1.5.

FormatJson por defecto escapa no ASCII; no es JCS. Incluso su opción sin
escapes no acredita el orden UTF-16 ni rechazo de duplicados. ParseJson
por defecto preserva distinción de mayúsculas en mapas, pero el acceso con
punto es insensible a mayúsculas. Usar acceso indexado y comprobar claves
exactas; verificar JSON crudo antes de que un parser pueda ocultar claves
repetidas. Los mapas de cabeceras deben detectar colisiones antes de
materializarlos en una estructura insensible a mayúsculas. roEVPDigest
ofrece SHA-256; no se presume que FromAsciiString reproduzca los bytes UTF-8
requeridos para caracteres no ASCII ni se reutiliza sin prueba el helper
histórico de PIN. Los fixtures V01–V15 congelan bytes esperados y huellas;
V06 es solo un vector de orden UTF-16, no un nombre válido de cabecera HTTP.
Solicitar ejecución del mismo corpus en BrightScript y C#; Python y Node
son verificadores de referencia de fixtures, no implementaciones del binding.

C03 — Acuerdo condicionado sobre campos de respuesta
---------------------------------------------------

Se conserva literalmente la tabla candidata de ADD-0001 (22 pares de ruta
y código). Los ejemplos W01–W14 son vectores propuestos, no resultados
del parser. W02 debe confirmar presencia/ausencia exacta de sid, playUrl y
encoder en 202 pending; no aceptar reproducción en 202. Confirmar campos
de correlación de errores y 503 renew antes de usar su tratamiento temporal.
BridgeTask hoy termina ante código distinto de 200 y descarta el cuerpo;
cualificar RetainBodyOnError y decodificación estricta de respuestas HTTP
de error sin exponer datos sensibles. No aceptar data.ok como v1; ningún
 200 sin estado correcto, SID no vacío y correlación acreditada.

C04 — Acuerdo
-------------

Mantener los nueve casos ya preparados y sus cuatro candidatos RED;
no sustituirlos por vectores JSON. Capturar contexto inmutable del nodo,
generación, origen, instancia autenticada, epoch, versión y requestId.
El playUrl se acepta solo tras validar destino protegido y correspondencia
con el contexto. Separar el rechazo local de la confirmación de cancelación
remota. Las siete preimágenes verificadas incluyen BridgeTask y player.

C05 — Acuerdo
-------------

Suprimir issue/start si no hubo despacho; si se perdió respuesta de issue,
repetir exclusivamente el mismo contexto en el origen autenticado capturado
para recuperar ticket, sin admitir el productor retirado. Cancelar el ticket
recuperado y retener contexto hasta disposición; pérdida HTTP no cancela.
La ruta histórica StopPcBridge usa PcBridge_LoadHost si el host capturado
es vacío; ningún camino v1 podrá emplearla como fallback. Conservar guarda
R02. Precisar con W02 el resultado de replay de issue si el ticket ya fue
cancelado o expiró, sin recrear identidad ni ampliar plazo.

C06 — Acuerdo condicionado
-------------------------

Una renovación pendiente por identidad vigente; timer monotónico local.
403/409 retiran la identidad local, 503 no amplía lease. Propuesta de cálculo
conservador: anclar leaseRemainingSeconds al instante monotónico local de
inicio de la petición (descontar tiempo transcurrido completo, no sumar
latencia a la vigencia); confirmar redondeo hacia abajo en el servidor y
margen/temporización de retry con W02. No comparar acceptanceDeadline
con reloj local. Falta aclarar cómo se obtiene el límite conservador inicial
tras 200 accepted: el contrato no enumera leaseRemainingSeconds en /session.
No agregarlo unilateralmente ni inventar una extensión local. Solicitar
adjudicación de uso del perfil 90 s a partir de un instante conservador
acordado o de una renovación confirmada temprana. No revivir un expirado.

C07 — Acuerdo
-------------

Ranura exclusiva por instancia Bridge autenticada; clientInstanceId no es
prueba de autorización. Transferencia explícita de operador y revocación
atómica; nuevo epoch invalida tickets antiguos y cancela renew local.
Reconciliación de procesos/directorios antes de admitir queda en W02.
No reemitir intención retirada después de cambio de epoch ni habilitar
legacy como bypass. Sin incompatibilidad semántica adicional detectada.

Fuentes técnicas consultadas
----------------------------

* https://www.rfc-editor.org/rfc/rfc8785.html
* https://developer.roku.com/dev/docs/rourltransfer
* https://developer.roku.com/dev/docs/ifurltransfer
* https://developer.roku.com/dev/docs/global-utility-functions
* https://developer.roku.com/dev/docs/ifassociativearray
* https://developer.roku.com/dev/docs/expressions-variables-types
* https://developer.roku.com/dev/docs/roevpdigest

Conclusión: se solicitan confirmación W02 y adjudicación X03; no se cambió
el protocolo, no se ejecutó BrightScript y no se acredita RED funcional.
