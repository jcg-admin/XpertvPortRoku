NET-09 — Vistas UML del Portal
==============================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Tres fuentes PlantUML candidatas de la arquitectura AS-IS, con alcance
explicito. Se registran en el catálogo de versiones de diagramas.

* ``portal-components.puml``: MainScene, HomeScreen, VideoPlayer, kit,
  Portal API, XuperTask, servicio Portal, OTA, SLB/medios, Bridge y sonda.
* ``portal-sequence.puml``: construcción, orden, intentos, aceptación
  lexical, preferencia, interpretación y señal de renovación.
* ``portal-session-state.puml``: ciclo conceptual de sesión local,
  registro, activación, renovación, reintento y actualización de kit.

Rutas: ``doc/architecture/diagrams/``. Se verifican identidad, registro,
marcadores de inicio/fin y referencias de las fuentes. No se dispone de
PlantUML ni Sphinx en el ambiente cualificado; SVG y construcción de
la documentación quedan pendientes, sin sustituir los originales.
Las transiciones de concurrencia y finalización nativa no se acreditan.
Véanse :doc:`/analysis/portal-session`, :doc:`host-selection` y
:doc:`ota-session` para límites y trazabilidad.

Evolución 0.2.0 — Cualificación de fuentes
------------------------------------------

Se actualizan las tres fuentes UML existentes con las fronteras de revisión,
notificaciones retenidas, selección OTA y procedencia de destinos.
El control ``document-qualification.json`` conserva identidades de fuentes,
marcadores, referencias RST, entradas simples de toctree y validez XML de
SVG existentes. No sustituye un parser RST ni la sintaxis PlantUML real.
Sphinx, Furo, Docutils y PlantUML no están disponibles en el perfil
inspeccionado. No se generaron SVG nuevos ni una construcción Sphinx.
Se conserva la adquisición exacta de 30 originales como impedimento
específico de cualificación; sin renovar autorización ni repetir DNS.
