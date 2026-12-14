Grupos HLS y cancelación del sondeo
====================================

B-02 · WS06, WS09, WS19 y WS23. Ejecutar desde la raíz en Linux con
/proc, Bash y las dependencias de :doc:`/engineering/toolchain`::

   source build/env.sh
   python3 -B .agents/tools/groups.py

El ensayo compila el sondeo, la clasificación y el mapeo de la fuente
mantenible con Roslyn. El motor de expresiones regulares es .NET.
Se sustituye CanStart por un reloj del arnés de :doc:`/requirements/audio-selection`.
Para bloquear la lectura se usa una FIFO local sin escritor. Un lanzador
registra el PID y se reemplaza por FFmpeg. Se verifica que el proceso
exista durante la espera y desaparezca antes de inspeccionar el resultado.
Se revoca el permiso a los 800 ms en el primer caso. El segundo deja
expirar el límite interno de 2500 ms. En ambos se obtiene el mapa opcional.
Esto cubre la interrupción durante el sondeo, sin simular el cambio de
sesión completo de Windows.

La entrada MPEG-TS combina seis PID de audio sin título, dos pistas de
español empatadas, una pista sin idioma y una pista de seis canales.
Cada tono se identifica mediante cruces por cero durante un segundo de
audio decodificado, con tolerancia de cuatro Hz. Se aplica el mapa de
la prueba .NET a la plantilla libx264 de LaunchTranscode. Los empates
conservan el orden original. Se mantienen las seis pistas, pero la
mezcla a estéreo pierde la distribución multicanal.

Se remultiplexa la misma salida sin recodificar para separar el efecto
de la agrupación del efecto de limitar pistas. El primer control aplica
el límite de :doc:`/engineering/assembly-detail`. Omite francés y portugués. El segundo
conserva ambos. FFprobe enumera las pistas de cada lista maestra y se
comprueba una sola opción predeterminada, la primera. Se verifican los
idiomas, los enlaces a las listas individuales, su cierre y cada tono.

La agrupación no requiere limitar la salida a cuatro en esta versión
de FFmpeg. Conservar más pistas es una mejora de cobertura con costo
de procesamiento pendiente de medir. La lista simple sigue sin ofrecer
la selección por grupo de una lista maestra. Los controles no ejecutan
el EXE histórico ni demuestran que un televisor reconozca las pistas.
Queda evaluar sincronización, cambio de pista en reproducción y costo
antes de adoptar otro formato en el producto.

.. literalinclude:: ../../research/runs/exec03/groups.log
   :language: text

Ensayo independiente del Worker-02
----------------------------------

En Linux, usando FFmpeg real, las opciones de salida obtenidas de la
fuente y un mapa explícito de prueba, se conservaron seis pistas estéreo
con frecuencias 600, 800, 500, 700, 900 y 400 Hz. El mapa reordenó los
ordinales de entrada 2, 4, 1, 3, 5 y 0. La lista HLS simple no contenía
EXT-X-MEDIA; los seis PID se verificaron en el segmento MPEG-TS, no en la
salida de FFprobe de la lista. No se ejecutó el algoritmo C# de sondeo ni
se cualificaron grupos alternativos en Roku en este incremento.

El control adicional agrupado con FFmpeg conservó cuatro o seis pistas
según el mapa explícito. Con cuatro omitió 900 y 400 Hz; con seis conservó
todas las señales. Se observó un grupo group_main, nombres audio_1 a
audio_6, un DEFAULT=YES y ningún atributo AUTOSELECT en la versión
instalada. Esta variante es experimental y no modifica la salida C# ni
acredita selección efectiva en Roku.
