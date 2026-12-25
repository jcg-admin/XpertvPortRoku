NET-07 — Fronteras de confianza y datos
=======================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Obligaciones candidatas, no requisitos aprobados ni nuevas asignaciones.
Trazabilidad a NET-01–NET-06, NET-08 y SEM-01–SEM-05.

* NET-RQ-01: identificar la revisión de configuración utilizada por cada
  solicitud y su interpretación; demostrar coherencia ante sustitución.
* NET-RQ-02: separar transporte, JSON, código de operación, contenido,
  vigencia de respuesta y decisión de preferencia. NET08-12/13.
* NET-RQ-03: cualificar procedencia y alcance de destinos, TLS y política
  de HTTP fallback antes de cualquier uso real. Evitar registrar claves,
  tokens, identificadores de sesión y dispositivo o cuerpos sensibles.
* NET-RQ-04: identificar operación, propietario y admisión de resultado
  durante renovación; no confundir condición local con vigencia remota.
* NET-RQ-05: cualificar autenticidad, monotonicidad y publicación de OTA
  por separado; no transferir autoridad desde la configuración Roku a D04.
* NET-RQ-06: definir alcance de reintentos, tiempos y cancelación, incluida
  disposición de recursos; distinguir intento de entrega efectiva.
* NET-RQ-07: separar Portal, SLB/CDN, OTA, sondas y Bridge LAN en identidad,
  datos y responsabilidades de acceso; no asumir lista fija exhaustiva.
* NET-RQ-08: clasificar resultados y errores sin inferir autorización de
  HTTP 200, código lógico o marcador local. Conservar observaciones con
  procedencia, oráculos y limitaciones.

No se especifica una nueva interfaz, identificador universal, política de
bloqueo, cifrado ni restauración. La identidad criptográfica de bytes no
prueba por sí misma autenticidad o coherencia semántica. No se ha descifrado
el kit ni se ha ejecutado tráfico real. La evaluación jurídica de servicios,
acceso y distribución permanece fuera de esta cualificación.

Evolución 0.2.0 — Disposición de cualificación
----------------------------------------------

NET-RQ-01/02/04: E01–E07 y E10–E18 identifican fronteras discriminantes de
revisión, transporte y renovación. NET-RQ-03/07: E08–E09 y E32–E38 más la
matriz de procedencia identifican diferencias entre familias. NET-RQ-05:
E19–E31 establecen obligaciones de versión, persistencia y cache.
NET-RQ-06/08: E07/E14–E18/E32–E35 caracterizan clasificación, límites y
reintentos. M01–M16 materializan alternativas abstractas, sin autoridad
institucional. No se impone esquema permitido, política de reintento,
monotonicidad o identidad de ocurrencia sin adjudicación. Los ocho
requisitos permanecen candidatos y abiertos.
