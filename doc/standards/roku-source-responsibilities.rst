Responsabilidades de las fuentes activas
========================================

Esta revisión delimita los módulos de source/ y registra las dependencias que
no se deben modificar mediante un renombrado masivo. No acredita ejecución
física de los componentes SceneGraph.

* AppTitleVersionLabel: adaptación de roAppInfo para la etiqueta compartida
  por Inicio, Ajustes y diagnóstico. El manifiesto es la fuente de los datos;
  el formateo no repite el título comercial ni inventa una versión.
* BrandAttribution y HelpContent: atribuciones y contenido de ayuda, no
  catálogos del proveedor ni reglas de reproducción.
* ChannelUtilities: utilerías de texto, consultas y presentación. Se retiró
  GetAppVersion porque no tenía consumidores y devolvía un valor fijo distinto
  de la versión del manifiesto.
* DeviceFeatureFlags y HardwareCapabilities: banderas y capacidades del
  dispositivo, no pruebas de que una fuente se pueda reproducir.
* Main: entrada de la aplicación; MainScene dirige la carga automática.
* PortalApi: operaciones y resultados del proveedor. Conservar códigos,
  parámetros, rutas y campos externos. No añadir pantallas de acceso.
* PortalIdentityHelpers y PortalSessionState: contexto interno, persistencia,
  renovación y compatibilidad. No se trasladan las arquitecturas de acceso
  de las referencias multiplataforma.
* ProtocolAndParentalControls: límites y contratos heredados. Separar nuevas
  responsabilidades sólo mediante pruebas específicas de sus consumidores.
* VisualTheme: estilos y recursos visuales; no controla los reintentos.

Se conserva Dynamic en puntos que reciben datos heterogéneos del SDK o del
proveedor. Para los contratos internos nuevos, preferir tipos explícitos
cuando la evidencia cubra valores normales y ausencia de datos. No se
convirtieron las firmas heredadas por búsqueda y sustitución.
