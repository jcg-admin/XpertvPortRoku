Descubrimiento y cambio de audio en el cliente
================================================

XPR-EXEC-04 · A-04. Ejecutar desde la raíz con las herramientas de
:doc:`/engineering/toolchain`, brs 0.45.0 y Linux::

   source build/env.sh
   python3 -B .agents/tools/selector.py

Límite entre productor y reproductor
-------------------------------------

El ensayo ejecuta :doc:`/architecture/groups`. Los tonos pasan por sondeo y mapeo
.NET, transcodificación y remultiplexado FFmpeg. La lista maestra de
control ofrece dos pistas spa, eng, und, fra y por. Se leen los idiomas
de esa lista y se asignan identificadores sintéticos T1 a T6 en orden
de aparición. El campo TrackName sustituye a Track en T6. Esta adaptación
modela el resultado del descubrimiento nativo de SceneGraph. El puente
actual entrega una lista simple con las seis pistas en sus segmentos.

El arnés de brs ejecuta las funciones de menú y selección de 5ac93.brs.
Sustituye el nodo Video por un objeto con campos, el dibujo por un contador,
el aviso visual por un registro y el cambio de variante por su índice.
Los tonos se verifican en los medios antes de esta frontera. Queda
pendiente observar qué pistas enumera Video en cada tipo de lista y
si cambiar audioTrack conmuta el audio sin afectar posición ni sincronía.

Contratos discriminantes
-------------------------

* El observador lee availableAudioTracks del nodo vigente. Con T3 activa
  gana T1 por empate entre dos pistas españolas. El ciclo rápido avanza
  a T2, T3, T4, T5, T6 y T1. El retroceso elige T6. Una notificación
  posterior respeta la preferencia manual. Un identificador activo
  ausente deja la primera opción marcada como referencia para el ciclo.
* En 5650277, intercalar una pista sin identidad o repetir la activa
  dejaba el ciclo atascado en T1. GetAudioChoices conserva ahora sólo
  la primera aparición de cada identidad no vacía. Se alcanza T5 o T6
  respectivamente. Las dos pistas spa se mantienen porque sus identidades
  son distintas. Con una sola pista y variantes a, a, b se cambia al
  índice 2. Sin pistas ni variantes se muestra la opción predeterminada.
* OnControlChanged retira content al detener. En 5650277, una notificación
  posterior podía escribir T1 y pedir un dibujo si el menú estaba abierto.
  OnAvailableAudioTracks ahora comprueba que aún exista contenido. En la
  prueba T3 se conserva y no se solicita dibujo. El menú se mantiene
  abierto artificialmente para detectar el efecto adicional.
* Con otro contenido activo, un evento con lista anterior en su carga
  no reemplaza las pistas actuales T3 y T5. Al incorporarse T2 a la
  lista vigente se selecciona español. Si el propio campo nativo conserva
  datos viejos al cambiar content, esta prueba no identifica su generación.
  Falta medir ese orden de notificaciones en el reproductor real.

.. literalinclude:: ../../research/runs/exec04/selector.log
   :language: text
