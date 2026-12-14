Presupuesto y propiedad de la sesión del puente
================================================

D-05 · WS04, WS09, WS13 y WS14. En la fuente 69f16db, HandleSession
intentaba hasta tres orígenes con dos codificadores. Cada LaunchTranscode
obtenía otros 14 s. El canal deja de esperar a los 18 s. Con un reloj que
avanza 120 ms por iteración se observaron 84 240 ms y seis inicios.
Al simular una sustitución, el intento antiguo terminaba el proceso nuevo.
Apagar el servidor durante la espera tampoco impedía los cinco inicios
posteriores. Son observaciones del programa aislado con dobles.

.. image:: diagrams/ownership.svg
   :alt: Transiciones de una solicitud y pérdida de propiedad

La fuente actual usa un presupuesto monotónico de 15 500 ms compartido.
Se mantienen los 14 s por intento dentro del presupuesto. Se reserva margen
para el sondeo y para la espera de cierre de hasta un segundo. Detener o
reemplazar invalida la generación. Sólo su dueño puede limpiar el intento
fallido. El callback de salida sólo cambia el estado si corresponde al
proceso vigente. El bloqueo protege la publicación y el inicio, sin esperar
la terminación dentro de la sección crítica.

WS15. Se retiraron argumentos completos de FFmpeg, stderr sin filtrar,
título solicitado y direcciones de reproducción de los registros afectados.
Se conservan estados, codificador y códigos de error. Esto no limpia registros
históricos ni cambia la forma en que el sistema operativo muestra argumentos.

Evidencia y límites
-------------------

Con el SDK 8.0.428 en PATH, ejecutar python3 .agents/tools/deadline.py --baseline
y luego python3 .agents/tools/deadline.py. Roslyn compila los ciclos extraídos.
En la base se simula el lanzamiento y se conserva el ciclo de espera.
En la corrección se compila LaunchTranscode con un proceso falso. Se
sustituyen reloj, transporte y archivos. Cero en HTTP indica retorno sin
enviar respuesta al cancelar. El ensayo no garantiza un límite de pared
para creación de procesos, disco, bloqueo o escritura de red. Tampoco
identifica peticiones /stop atrasadas que lleguen después de otra sesión.

.. literalinclude:: ../../research/runs/deadline.log

.. literalinclude:: ../../research/runs/deadline_green.log

Compilación cruzada
--------------------

En Linux se usó Roslyn del SDK 8.0.428 con lenguaje C# 5 y referencias
Microsoft.NETFramework.ReferenceAssemblies.net48 1.0.3 obtenidas de NuGet.
Usar dnfile 0.17.0 y pefile 2024.8.26 como en :doc:`/quality/desktop-check`::

   export XPR_NET48=/tmp/xpr-net48.nupkg
   curl -fsSL https://api.nuget.org/v3-flatcontainer/microsoft.netframework.referenceassemblies.net48/1.0.3/microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg -o "$XPR_NET48"
   python3 -B .agents/tools/crossbuild.py

El verificador exige la huella de la referencia, compila ambos formularios
en un directorio temporal y comprueba puntos de entrada CLR y contenido
del ZIP integrado. No ejecuta ni reemplaza los binarios de distribución.
La compilación por sí sola no demuestra equivalencia ni operación en Windows.

.. literalinclude:: ../../research/runs/crossbuild.log
