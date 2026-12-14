Tuberías del proceso y sondeo de codificadores
===============================================

XPR-EXEC-03 · CC22–24. En Linux, desde la raíz y con strace 6.13
con soporte de pilas, ejecutar en Bash::

   source build/env.sh
   python3 -B .agents/tools/pipes.py
   python3 -B .agents/tools/pipes_encoder.py --baseline
   python3 -B .agents/tools/pipes_encoder.py

El tercer comando devuelve 1 al reproducir las dos fallas de 497e95b.
El cuarto devuelve 0 con la corrección. Los ensayos compilan métodos
del puente en un arnés .NET 8. Ningún EXE del producto se ejecuta.

R-04 · Propiedad del par retenido
----------------------------------

En :doc:`/quality/experiments/lab`, los dos extremos adicionales aparecieron al disminuir
el montículo administrado en el ciclo 38 de descriptors.log. Se repitió
el ensayo instrumentando cada muestra con el contador de recolecciones
de generación cero y los inodos de las tuberías. Se unió cada par
retenido con la llamada pipe2, el hilo creador y su pila nativa.
Las trazas y los identificadores efímeros sólo se usan en memoria y en
un directorio temporal. Se conserva la huella del arnés en la bitácora.

* En el control, tras inicializar la consola y antes de iniciar FFmpeg,
  GC.Collect generó el par. Una segunda recolección no lo multiplicó.
  FFmpeg recibió una entrada ausente, se consumió y cerró su lector de
  diagnóstico y el conjunto de tuberías volvió al del segundo muestreo
  posterior a la recolección.
* En el ensayo natural, la primera recolección observada también añadió
  un par de un mismo inodo con idéntico sitio de creación en libcoreclr.so.
  El número de ciclo y el hilo concreto pueden variar. La prueba exige
  observar la transición dentro de la ventana. Si no ocurre, revisar
  duración, versión y presión de memoria antes de interpretar el fallo.
* Los extremos de lectura y escritura aparecieron con flags iniciales
  cero. Ningún hijo FFmpeg observado al producir el primer segmento
  conservó el par. Se desconoce qué llamadas posteriores cambian las
  banderas y qué datos circulan por la tubería interna. Se observó
  hasta el último muestreo del proceso .NET, tras detener la escucha.

.. literalinclude:: ../../research/runs/exec03/pipes.log
   :language: text

La escucha local en puerto efímero pertenece al arnés. Por intercambio,
un cliente conecta y el servidor entrega el socket aceptado al trabajador
que ejecuta HandleClient. Se verifica cierre HTTP y EOF, incluso para el
segmento pendiente que termina con 404 al cancelar. Se retira el proceso,
su directorio y el estado de sesión. El recuento vuelve al inicial
mientras sigue la escucha y disminuye en uno al detenerla. El relay
de medios no mostró conexiones huérfanas ni un túnel en esta muestra.
La evidencia atribuye el par adicional reproducido al runtime Linux,
sin demostrar idéntico comportamiento de Windows ni determinar
retroactivamente los inodos del ensayo anterior.

R-05 · Hijos tras agotar el plazo
-----------------------------------

DetectEncoder inicia por separado QSV, NVENC y AMF. Un doble local
registra cada intento y representa tres comportamientos. El primero
sigue activo más de 3.5 segundos, el segundo acepta sólo NVENC y el
tercero añade un MiB en stderr antes de responder como el segundo.
El arnés comprueba los procesos de esa ejecución al regresar el método
y después señala la terminación a los dobles restantes.

.. literalinclude:: ../../research/runs/exec03/pipes_encoder_before.log
   :language: text

La versión anterior cerró el objeto Process sin terminar los tres hijos
lentos. Una salida de diagnóstico grande bloqueó la escritura del hijo
y provocó selección incorrecta de libx264. Ahora se inicia la lectura
asíncrona y, al salir de cada intento, se solicita terminar el proceso
que siga vivo y se espera hasta 500 ms adicionales. Se conserva el
orden de preferencia y el plazo de 3500 ms por intento.

.. literalinclude:: ../../research/runs/exec03/pipes_encoder_after.log
   :language: text

El plazo de espera no garantiza que el sistema operativo permita matar
el proceso. Queda validar el comportamiento con Windows Forms y
codificadores físicos. La prueba sólo cubre el hijo directo del sondeo.
