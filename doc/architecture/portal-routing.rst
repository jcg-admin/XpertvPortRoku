Selección y diagnóstico de PortalCore
=====================================

La solicitud toma una instantánea de la configuración activa. Sólo se
forman rutas HTTPS a destinos de esa lista; el servidor preferido se usa
primero únicamente mientras siga autorizado. Una lista proporcionada pero
vacía no vuelve a habilitar las rutas predeterminadas. Si no hay lista, se
conservan los diez orígenes históricos de Roku como predeterminados. El
inventario ``doc/engineering/portal-host-inventory.json`` coincide con
los doce nombres únicos de Dirección: diez predeterminados de Roku y
dos referencias candidatas de Windows, localizadas en
``MainWindow.Session.cs`` y ``Program.cs``. El estado de cualificación
no depende de la procedencia. No se verificó acceso nativo a ninguno en
esta revisión. Las candidatas no se agregan al respaldo y requerirán
configuración explícita autorizada. Los avisos de Windows, los resolutores
DNS y los CDN no pertenecen a esta lista.

Un rechazo HTTP definitivo no se repite en otro origen. En particular,
401 y 403 conservan su código y no se reintentan aunque un intento previo
haya recibido 503. La recuperación admite timeout, error de transporte o
HTTP 408, 502, 503 y 504. El Task principal limita la secuencia a seis
intentos y cancela la transferencia vencida. El presupuesto limita la espera
programada por intento, no el tiempo extremo a extremo. Se entrega una
envoltura válida sin reescribir el resultado del proveedor. Sólo una
respuesta de negocio exitosa de un origen alterno permite guardar la
preferencia. En caché o Favoritos se retira antes la
solicitud anterior para que su respuesta tardía no cambie filas ni foco.

La inspección de dnsx.js de Hisense distingue veinte configuraciones de
resolución de ocho entradas de arranque con dieciséis asociaciones IPv4.
No se incorporan direcciones de respaldo, resolutores alternativos ni
mecanismos para eludir restricciones. La caché y la procedencia de un
resultado son patrones de diagnóstico, no autorización de acceso.

Diagnóstico y alcance de la evidencia
--------------------------------------

Ajustes separa el enlace local del estado de Internet guardado por Roku.
Consulta `ifDeviceInfo <https://developer.roku.com/dev/docs/ifdeviceinfo>`_
para las dos lecturas. El estado no disponible se distingue del fallo.
Abrir Ajustes no fuerza una consulta ni renueva la sesión. Las demás
capas siguen sin observación directa en esa pantalla.

* **DNS:** un error genérico de transporte o un código negativo inyectado
  no identifica la causa. Se requiere una señal de resolución específica
  del destino autorizado. No se consultó DNS de las referencias.
* **HTTP:** cuenta la respuesta del intento vigente, no un evento tardío.
  El arnés local verifica respuestas sólo de un servidor loopback.
* **PortalCore:** exige interpretar la envoltura y su resultado para la
  operación. HTTP 200 por sí solo no equivale a acceso de catálogo.
* **CDN:** exige evidencia propia de una fuente multimedia autorizada.
  El resultado de Portal no basta.
* **Reproductor:** distingue una fuente entregada, el estado del nodo
  vigente y la confirmación física de imagen y audio.

Los dobles comprueban invocación de cancelación, límites y rechazo;
no acreditan cancelación nativa. El HTTP por loopback y el transporte
simulado permanecen separados de C06. No se ejercieron red de proveedor
ni Roku físico.
