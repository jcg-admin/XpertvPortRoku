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
