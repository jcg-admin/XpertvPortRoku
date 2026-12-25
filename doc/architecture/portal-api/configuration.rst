NET-02 — Configuración del Portal
=================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

``source/72ab4.brs`` conserva las funciones ``v4a21_*``. La configuración
empaquetada se contrasta con la copia OTA y se usa la caché según ``ota_gen``.
El criterio de versión observado toma como piso la versión empaquetada. No
se demuestra monotonicidad respecto del OTA activo. La validación de forma
observada no acredita por sí sola autenticidad criptográfica independiente.

El artefacto ``rsc/4d91.dat`` se identifica por tamaño y SHA-256 en el
inventario sin descifrarlo. No se reconstruyen claves, tokens ni credenciales.
Los campos ``base``, ``hosts``, ``ops``, ``headers``, versión y marcador ``kv``
participan en selección, construcción de solicitudes e identidad de sesión.
``v4a32`` forma el cuerpo desde la operación y los datos disponibles; el
contexto incluye datos de dispositivo/sesión según la plantilla activa.

``Api_OpTask`` lee el kit, llama ``v4a32`` (que también lee configuración),
construye URLs y encabezados. ``Api_PortalHosts`` puede leer el kit otra vez;
``Api_ParseOp`` puede utilizar el kit vigente al interpretar datos. La
inspección identifica una obligación de coherencia de revisión, no demuestra
una mezcla alcanzable nativamente. La preferencia ``xuper_prefs.portal_host``
no sustituye el kit ni concede autoridad. Véase :doc:`host-selection`.

Evolución 0.2.0 — Coherencia de revisión
----------------------------------------

E01 confirma la solicitud estable; E02 inyecta tres lecturas de kit distintas.
La ruta de construcción combina la revisión inicial, la del cuerpo y la
población de hosts obtenida después. El encabezado y el cifrado se modelan
con etiquetas sintéticas; no se inspeccionan claves ni se acredita ejecución
concurrente nativa. E03–E05 separan interpretación dependiente del kit
vigente y respuesta con datos de tipo objeto. La decodificación por doble
falla ante una clave sintética diferente. No es una prueba criptográfica.

Obligación candidata NET-RQ-01: establecer un contexto identificable por
solicitud, conservar la revisión utilizada para construirla y determinar la
admisión del resultado respecto del propietario vigente. El modelo abstracto
M01–M09 discrimina esas dimensiones sin introducir campos de producción.
