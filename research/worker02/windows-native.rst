Cualificación nativa pendiente — Desktop Engineering
====================================================

Alcance y precondiciones
------------------------

Usar una VM Windows aislada y autorizada, sin Roku físico, salida OTA,
credenciales reales, cambios de firewall ni exploración de red. Obtener
los candidatos propios y el SDK y referencias .NET Framework 4.8 de las
identidades fijadas por el proyecto. No ejecutar los EXE de referencia.
Registrar SHA-256 del candidato, versión de Windows, CLR, FFmpeg y
herramientas. Ejecutar exclusivamente contra fixtures loopback y dobles
inyectados; si una ruta requiere un dispositivo o red real, marcarla
bloqueada. El proceso de test debe usar STA y un message loop real.

Matriz de casos discriminantes
-----------------------------

.. list-table::
   :header-rows: 1
   :widths: 10 43 47

   * - ID
     - Estímulo
     - Oráculo
   * - N01
     - Cerrar formulario Bridge mientras BeginSetup espera un resultado.
     - El callback no inicia listener ni toca controles destruidos;
       registrar excepción, hilos y sockets antes y después.
   * - N02
     - Cerrar Bridge entre encolado de Log/SetStreamLabel y despacho.
     - No hay excepción no controlada ni acceso posterior al cierre.
   * - N03
     - Detener e iniciar Bridge mientras AcceptLoop anterior sale.
     - Un solo propietario del listener; no se aceptan trabajos de la
       generación anterior tras reiniciar; observar EOF y retiro.
   * - N04
     - Cerrar MainForm con descarga pendiente y callback ya encolado.
     - packageEpoch invalida selección; no hay archivo nuevo tras cierre.
   * - N05
     - Cerrar MainForm con consulta, prueba o instalación simulada pendiente.
     - Los callbacks de progreso/error no acceden a UI destruida; tareas
       se retiran y no quedan respuestas ni archivos propietarios.
   * - N06
     - Forzar error al borrar archivo descargado (handle abierto).
     - Medir retención y reintento; no perder identidad de recurso hasta
       resolver disposición. No borrar archivos del usuario.
   * - N07
     - Servir HTTP 401/503, cuerpo truncado y cierre durante lectura.
     - Distinguir Dispose de respuesta, cierre de stream y conexión;
       comprobar con trazas y contadores de recursos.
   * - N08
     - Repetir sustitución de sesión y cancelación de FFmpeg con seis pistas.
     - Sin crecimiento persistente de hijos, handles o temporales en
       intervalo medido; distinguir pipes del runtime de pipes del hijo.

Procedimiento
-------------

Para cada caso crear barreras antes y después de BeginInvoke, publicación
de SID y disposición de recursos según corresponda. Usar un watchdog de
prueba, liberar barreras en finally, muestrear handles, hilos, conexiones,
procesos y directorios antes/después, registrar excepciones y códigos de
salida. Conservar primero RED sobre revisión exacta, luego GREEN y
regresiones si hay defecto confirmado. Las pruebas históricas de CoreCLR
no sustituyen N01–N08. No declarar N5 ni cambiar fuentes con base en el
modelo Python de este incremento.
