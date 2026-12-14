NET-05 — Ciclo de vida de sesión
================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

``v4a26`` verifica un identificador local de usuario y coincidencia de
``kv`` con el kit vigente; no acredita frescura del token ni vigencia remota.
MainScene inicia registro si la condición local no se satisface; secuencia
``RegisterAccount -> snToken -> OnRenewSnToken -> active -> OnRenewActive``.
La respuesta activa aceptada guarda campos de sesión y el marcador de
configuración, cancela el temporizador de reintento y puede refrescar Home.

``Api_ParseOp`` interpreta código de respuesta y puede señalar ``sessionStale``.
``v4a37`` contempla códigos conocidos y limita la renovación por otros
códigos mediante marca temporal (1800 s). No todo error demuestra una sesión
expirada. ``OnSessionStale`` solicita comprobación OTA y aplica guardas de
renovación. ``RenewFailed`` conserva una sesión local considerada válida o
programa 5/10/20/40/60 s con tope por espera; no se acredita límite global.
La retirada de Tasks anteriores y la coincidencia de marcador no bastan para
probar causalidad de callbacks ni coherencia con una revisión de kit.

El modelo distingue estado local, solicitud en vuelo, resultado recibido,
admisión, persistencia, retiro y finalización efectiva. Relación con SEM-01,
SEM-02, SEM-04 y SEM-05; con F17–F19 y respuestas Bridge retenidas, sin
identificar protocolos distintos ni inventar campos de producción.
Las transiciones de renovación de MainScene son inspección estática; solo
la condición local y la señal de renovación de ``Api_ParseOp`` se probaron
con dobles. Pendiente cualificar callbacks, cambio de kit, resultados
retrasados y cancelación nativa.
