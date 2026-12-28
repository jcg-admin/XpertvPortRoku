Propiedad de recursos y recuperación local
==========================================

El SID del protocolo Bridge conserva su valor y sus URLs. El directorio de
sesión se genera de forma independiente y no se reutiliza dentro del proceso.
El arnés de asignación y retiro sobre archivos locales verifica que el
sucesor con el mismo SID conserva sus bytes después de retirar al anterior.
Se preserva el comportamiento del limpiador de arranque de una instancia.
Esto no acredita exclusividad entre procesos ni sustitución externa de una
ruta. No se incorporó el reintento de borrado; un arranque que comparte raíz
requiere pruebas de propiedad separadas. El arnés net48 fue sólo compilado.

La recuperación HLS conserva la ventana si no hay un alterno viable.
Vivo no abre categorías ajenas mientras espera columnas. Portal separa
los observadores de la tarea fallida antes de programar el reintento
existente. En VOD fallido o cancelado, los avisos de posición no cambian
la barra de progreso ni el subtítulo. Los límites del reloj SRT se
comprueban en el parser productivo sin ejecutar el renderizador nativo.

Todas las entradas son sintéticas o locales. Los RED de columnas y Bridge
se registran como extractos de resultados, sin rutas del entorno. La
comprobación de caché de herramientas es caracterización independiente:
reutilización de caché mixta, fallo controlado de enlace y colisión que no
sobrescribe archivos. No se ejecutó PowerShell, el producto ni Roku físico.
