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

La comprobación histórica sobre Linux usó Roslyn del SDK 8.0.428,
C# 5 y las referencias Microsoft.NETFramework.ReferenceAssemblies.net48
1.0.3. En la preimagen babc36ba, el antiguo script
.agents/tools/crossbuild.py (blob ecd62211d159c1bb8906ce5e2af334c2922aebe1)
verificaba la huella de las referencias, compilaba ambos formularios
en un directorio temporal y comprobaba las entradas CLR y el recurso
ZIP. El registro crossbuild.log conserva esa ejecución histórica;
no se ejecutaron ni sustituyeron los binarios de distribución.

La ruta actual build/desktop/crossbuild.py corresponde a un plan de
entradas de Bridge. No es el mismo verificador ni compila formularios.
Identifica fuentes, proyecto, versión y dependencias del plan, con
built=false y package_generated=false. La variante de plan de release
requiere además revisión y versión exactas. Su salida no acredita
una construcción Desktop, Installer, equivalencia de PE ni operación
en Windows. Cualquier compilación y cualificación requiere su perfil,
insumos y autorización correspondientes.

.. literalinclude:: ../../research/runs/crossbuild.log
