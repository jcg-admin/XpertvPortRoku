R-03 · Cancelación de segmentos pendientes
===========================================

WS23, WS04, WS09, WS13 y WS14. Con una lectura pendiente, el acuse de
parada llegaba en 0 a 7 ms pero la petición HTTP seguía abierta de 4023 a
4029 ms. En la fuente corregida terminó en 37 a 38 ms. Son tres muestras
por revisión. Se midió desde el envío de la orden de parada en ambos casos.

En d020980, HandleHlsFile comprobaba al entrar la identidad del contenido.
Al esperar un archivo aún ausente sólo observaba el plazo, el estado del
servidor y la bandera de salida. KillActiveStream retiraba la sesión sin
cerrar la escucha. El trabajo pendiente llegaba al límite de cuatro
segundos. Comprobar la identidad y el directorio en cada iteración y antes
de elegir la respuesta permite devolver 404 al retirar la sesión. El código
libera el bloqueo antes de escribir al cliente. Esto acorta la retención
del trabajador y de la conexión. No se observó una fuga permanente.

Ensayo con recursos reales
--------------------------

En Linux con procfs, Roslyn del SDK 8.0.428, Python y FFmpeg con lavfi y AAC,
ejecutar desde la raíz, por separado::

   python3 .agents/tools/lab.py --baseline
   python3 .agents/tools/lab.py

La primera orden debe registrar tres incumplimientos y salida 1. La segunda
debe registrar cero y salida 0. El umbral local de 2500 ms distingue la
cancelación del vencimiento normal con margen para el planificador. Si la
máquina está saturada, revisar el detalle antes de diagnosticar una regresión.

El ensayo compila los métodos HTTP, de lectura de archivos y de parada de
XuperTvBridge.cs. La primera línea por revisión registra la huella SHA-256
del programa de prueba generado. Se señala la entrada a la espera justo
antes de dormir 40 ms. La interfaz y la creación de sesión se sustituyen
por un montaje local. Cada ciclo inicia un proceso FFmpeg real, acotado
a 12 segundos de entrada, con una onda de 880 Hz y salida HLS temporal.
El proceso sigue activo cuando se inician las lecturas. Se usan conexiones
TCP locales con puerto efímero y sin acceso a dispositivos.

#. Una petición inicial de disponibilidad calienta el servidor.
#. En cada ciclo se espera una petición de segmento inexistente. En paralelo,
   dos lectores comparan el segmento generado byte por byte. Otros clientes
   solicitan la lista y la disponibilidad.
#. POST /stop llama al cierre de la fuente. Se verifica el 404 pendiente,
   la desaparición del proceso y su directorio y el retiro del estado.
   Se exige otro 404 para el segmento anterior y un 200 de disponibilidad.
#. Los 25 intercambios verifican longitud y fin de lectura. Después de cada
   ciclo el número de sockets propios debe volver al valor inicial.
   Al detener la escucha debe disminuir en uno.

En el ensayo actual el total de descriptores de archivo pasó de 69 a 76 en
el primer ciclo y quedó en 76 al terminar cada ciclo. Después del cierre
final se observaron 75. Los sockets pasaron de dos a cuatro durante la
espera y volvieron a dos en reposo. El último conteo de uno incluye los
recursos del entorno de ejecución. No se midieron estados TCP del sistema.
La memoria residente del proceso de prueba aumentó entre muestras. El
montículo administrado se midió sin forzar recolección. No se puede
atribuir el crecimiento a una fuga con tres ciclos y carga inicial de
bibliotecas. Falta un ensayo prolongado en Windows. La prueba no ejecuta
el formulario, la línea de transcodificación de producción, los EXE
históricos ni un canal en un televisor.

.. literalinclude:: ../../../research/runs/lab.log
   :language: text

Repetición y descriptores
--------------------------

Desde la raíz con build/env.sh activo ejecutar::

   python3 -B .agents/tools/lab.py --cycles 100

En research/runs/exec02/endurance.log se registraron 481 cierres de
481 intercambios en 60 ciclos, con esperas finales entre 30 y 46 ms.
El aumento de 76 a 82 descriptores en reposo motivó clasificar los
enlaces de /proc/self/fd sin publicar rutas. En descriptors.log se
repitió con 100 ciclos y 801 cierres. Entre el primer y último reposo
las referencias a DLL pasaron de 58 a 62 y los descriptores de tuberías
de 11 a 13. Los dos sockets se mantuvieron y no quedaron archivos de
sesión abiertos identificables por su ruta. Los últimos 62 reposos
tuvieron 82 descriptores. Se desconoce la propiedad de las tuberías.
No se infiere estabilidad de memoria a largo plazo.
