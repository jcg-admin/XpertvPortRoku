Audio bilingüe y selección de variantes
========================================

WS06 y WS09 · T07. En la revisión 69f16db, la transcodificación del
puente y la selección automática de VideoPlayer afectan el idioma en
etapas distintas. Para reproducir desde la raíz se requiere FFmpeg
con libx264, FFprobe, brs y el historial de Git.

.. code-block:: bash

   python3 .agents/tools/audio.py

D-03 · Pérdida durante la transcodificación
--------------------------------------------

Se crearon dos MPEG-TS sintéticos de cinco segundos a 24 cuadros por
segundo con video H.264 y dos pistas AAC. El tono de 440 Hz representa
inglés y el de 880 Hz español. Se intercambió el orden manteniendo las
etiquetas de idioma. FFprobe identificó dos PID de audio diferentes
en ambas entradas. La prueba toma de **installer/XuperTvBridge.cs**,
LaunchTranscode (433–455), la rama libx264, el mapeo y los parámetros
de salida HLS. Sustituye las rutas por archivos temporales y omite los
argumentos exclusivos de transporte HTTP.

* Inglés primero. En los tres segmentos quedó una pista AAC y el intervalo
  medido en la lista HLS contenía 440 Hz.
* Español primero. En los tres segmentos quedó una pista AAC y se
  midieron 880 Hz. La selección sigue el orden de origen.
* La opción **-map 0:a:0?** selecciona únicamente el primer flujo de
  audio si existe. AutoSelectSpanishAudio no puede recuperar en una
  pista nativa el audio descartado antes de construir el manifiesto.

La frecuencia se estima por cruces ascendentes de cero durante un segundo
a partir de 0.5 s, con tolerancia de tres cruces. No se midió sincronía
audiovisual en un televisor. La reproducción de D-03 cubre la invocación
de FFmpeg reconstruida, sin ejecutar los formularios ni probar aceleración
por hardware. La diferencia con los métodos disponibles en el ejecutable
está descrita en :doc:`/quality/desktop-check`. Falta verificar las dos pistas y
su elección en Windows antes de atribuir D-03 al binario.

Selección del canal
-------------------

El ensayo extrae seis funciones y subrutinas reales del canal. La dirección
del puente y el identificador activo son dobles de prueba. El objeto de
video es una estructura local, sin notificaciones automáticas del sistema.
Las entradas a VodVariantScore mantienen audio español, sin penalización
de contenedor y con hardware AVC sin HEVC. Menor puntaje indica preferencia.

.. list-table::
   :header-rows: 1

   * - Variante
     - Puntaje observado
   * - AVC 1080
     - 50
   * - AVC 720
     - 200
   * - HEVC 1080 sin puente
     - 20050
   * - HEVC 1080 con puente configurado
     - 350

Los puntajes se calculan antes de cualquier conexión. La configuración
del puente es suficiente para reducir la penalización. Queda pendiente
comprobar disponibilidad y recuperación de la reproducción en Roku.

Correcciones y regresión
------------------------

OnAvailableAudioTracks invoca AutoSelectSpanishAudio en
**components/5ac93.brs**. El ensayo mantuvo una selección manual en inglés
y eligió la segunda pista en español cuando las dos estuvieron disponibles
desde el inicio. Se comparan once salidas por revisión.

* A-01 · La primera lista contiene sólo inglés o inglés y francés.
  Al agregar español, la bandera autoAudioPicked impedía reevaluar
  la lista. Se difiere la marca hasta contar con un candidato válido.
  Ambas secuencias pasan de pista 1 a pista 2 después del cambio.
  Se preserva la elección manual. La entrega progresiva de pistas
  sigue pendiente de observación en un Roku.
* A-02 · El nombre «American English» obtuvo prioridad cero porque
  AudioTokenPenalty buscaba la subcadena «america». El mínimo entre
  la prioridad del idioma y del nombre superó al español genérico
  de prioridad 50. Ahora se exige una referencia explícita a la región
  latinoamericana en esa rama. El reproductor mantiene la pista
  española. Las etiquetas Latino y es-419 siguen dando prioridad cero.

Conservar los dos órdenes del audio y las listas progresivas como
regresión. Así se distinguen pistas descartadas por el puente de
decisiones del reproductor.

.. literalinclude:: ../../research/runs/audio.log
   :language: text

D-03 · Corrección en la fuente
-------------------------------

La salida usa ahora **-map 0:a?** para conservar cada pista disponible
en el mismo transporte MPEG-TS. La lista y el directorio conservan sus
rutas. No se introdujeron variantes HLS independientes. El ensayo compara
la rama libx264 de 69f16db con la fuente actual en ambos órdenes de idioma,
una pista y video sin audio. En cada ejecución se produjeron tres segmentos.
Las dos frecuencias y ambos idiomas sobrevivieron en las dos entradas
bilingües. El mapeo de todas las pistas aumenta el costo por pista.
Queda medir el consumo y la selección real en Roku y el puente Windows.
