Selección y diagnóstico de PortalCore
=====================================

La solicitud toma una instantánea de la configuración activa. Sólo se
forman rutas HTTPS a destinos de esa lista; el servidor preferido se usa
primero únicamente mientras siga autorizado. Una lista proporcionada pero
vacía no vuelve a habilitar las rutas predeterminadas. Si no hay lista, se
conservan los diez orígenes históricos de Roku como predeterminados. El
inventario de PortalApi identifica por separado las dos referencias Windows,
encontradas en MainWindow.Session.cs y Program.cs. Ningún dominio se
considera cualificado por su mera inclusión en la lista.

Un rechazo HTTP definitivo no se repite en otro origen. La recuperación
admite timeout, error de transporte o HTTP 408, 502, 503 y 504; el Task
principal limita la secuencia a seis intentos y cancela la transferencia
vencida. Un objeto JSON válido se entrega sin reescribir la respuesta del
proveedor. Sólo una respuesta de negocio exitosa de un origen alterno
permite guardar la preferencia. En caché o Favoritos se retira antes la
solicitud anterior para que su respuesta tardía no cambie filas ni foco.

La inspección de dnsx.js de Hisense distingue veinte configuraciones de
resolución de ocho entradas de arranque con dieciséis asociaciones IPv4.
No se incorporan direcciones de respaldo, resolutores alternativos ni
mecanismos para eludir restricciones. La caché y la procedencia de un
resultado son patrones de diagnóstico, no autorización de acceso.

Ajustes muestra únicamente el estado de Internet guardado por Roku, sin
sondear la red. DNS, HTTP, PortalCore, CDN y reproductor se identifican
como capas sin observación directa en esa pantalla. El resultado del
transporte no prueba resolución DNS, disponibilidad de contenido ni
reproducción. El loopback y el transporte simulado se mantienen fuera de
la cualificación física de C06.
