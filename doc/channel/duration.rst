Duración estimada de video TS
==============================

XPR-EXEC-05, sección 10. El reproductor de ``components/5ac93.brs`` entrega
URL, cabeceras y generación a ``Tasks/VodDurTask``. La tarea sustituye
cualquier cabecera Range heredada. La segunda petición usa el tamaño
obtenido en la primera. Si el objeto mide menos que la ventana, los
intervalos se superponen y pueden cubrir el objeto completo.

.. image:: duration.svg
   :alt: Peticiones parciales, temporales y validación del resultado

El origen debe responder 206 con Content-Range en bytes. Se cotejan
principio, fin, total decimal de hasta 15 cifras y tamaño en disco.
Una respuesta 200 podría descargar el objeto entero antes de que
llegue el evento. La comprobación limita la lectura en memoria.
Sigue pendiente medir en Roku el uso de disco, el comportamiento de
AsyncCancel y la posible supervivencia de temporales si STOP interrumpe
la tarea antes de DeleteFile. Los nombres incluyen la identidad de
roUrlTransfer para separar solicitudes simultáneas.

Se busca sincronía en tres paquetes de 188 bytes. Se conserva el primer
PTS de video y el último de ese PID en la cola. Se comprueban indicadores
PES, marcadores y errores TS. Una discontinuidad señalada en los paquetes
examinados del PID elegido invalida el cálculo. El intervalo en ticks de
90 kHz se trunca a segundos y debe estar entre 61 y 43199. Un retroceso
puede representar reinicio o vuelta de 33 bits. Queda sin publicar,
igual que una respuesta incompleta. La tarea no detecta discontinuidades
en la zona omitida, cambios de entidad del mismo tamaño ni el tiempo del
último cuadro. El orden de presentación también puede diferir del de
transmisión.

Prueba y lección
----------------

Ejecutar ``python3 -B research/duration.py`` con brs 0.45.0 en
``../.xpr/node_modules/.bin``. La salida esperada se conserva en
``research/runs/exec05/duration.txt``. El arnés sustituye las lecturas
en RunVodDur, la espera del puerto en ReadVodRange y los nodos de
SceneGraph en OnVodDurDone. Ejecuta la aritmética y el recorrido TS
del canal sin conexiones. Un objeto simulado de 8 GiB da 90 segundos.
Cambiar un byte del total de la cola impide la publicación.

Desuscribir el evento y detener la tarea puede dejar eventos en cola.
Se comprueban por separado otro nodo de la misma generación y una
generación anterior. Ambos conservan los 15 segundos iniciales.
Sólo el evento vigente los cambia a 150. Esta prueba protege el estado
del reproductor aun cuando la cancelación del transporte tarde.

Incremento Worker-01: identidad de entidad
----------------------------------------

Dos respuestas 206 de objetos distintos pueden compartir tamaño y PID.
Una muestra con PTS 90000 y otra con PTS 8190000 produce 90 segundos aun
si las entidades son distintas. El contraejemplo independiente no ejecuta
VodDurTask. Se propone usar un ETag fuerte y condicionar la segunda
petición mediante If-Range, contrastar el validador y descartar cualquier
respuesta incompatible. Si no hay validador fuerte, la estimación queda
sin identidad demostrada; no se afirma duración exacta. Los límites de
transferencia, limpieza de temporales y cancelación física siguen abiertos.
No se modificó el algoritmo sin poder ejecutar las pruebas BrightScript.
