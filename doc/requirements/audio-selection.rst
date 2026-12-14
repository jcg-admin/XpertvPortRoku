Selección de audio en la fuente conciliada
===========================================

WS06, WS09 y WS19. El punto de partida es la matriz CIL de
:doc:`/engineering/assembly-detail` y la corrección D-03 de :doc:`/architecture/audio`. Las funciones nuevas
se escribieron a partir de los contratos observados. No se ejecutó el EXE
histórico ni se trasladó su código decompilado.

Conciliación por contrato
--------------------------

* En la fuente antigua se seleccionaba un audio. En d020980 el mapeo
  opcional preservó todos en su orden original. El candidato conserva ese
  mapeo cuando no hay datos confiables y prioriza idiomas cuando los hay.
* HandleSession lee la sugerencia audioInfo del canal y sondea cada
  origen antes de intentar los codificadores. ProbeAudioTracks crea un
  proceso de FFmpeg sin salida multimedia y consume el diagnóstico en
  memoria. No se registra el texto. Si excede el límite de captura, no
  termina a tiempo o se cancela la sesión, se descarta el resultado.
  El sondeo comparte el presupuesto de :doc:`/architecture/deadline` y añade hasta
  2.5 s de espera por origen, con comprobaciones cada 50 ms y hasta
  250 ms para esperar el cierre tras solicitar terminación. Inicio y
  terminación reales del sistema operativo no tienen una cota garantizada.
* AudioMap reconoce el PID opcional de MPEG-TS, la etiqueta de idioma y
  los campos language, title y handler_name. Usa la sugerencia por posición
  si el idioma no se reconoce. SanitizeIsoLang acepta códigos ASCII de
  tres letras, convierte abreviaturas conocidas y usa und ante datos
  insuficientes. No certifica pertenencia al catálogo ISO.
* ClassifyAudioTrack asigna prioridades de 0 a 5 a español latino,
  español general, castellano, inglés, otros y portugués respectivamente.
  Los empates conservan el índice original. La clasificación no toma
  American English por español latino. Sólo pasan al mapeo índices
  calculados, indicadores de selección y códigos de idioma normalizados.
* LaunchTranscode incorpora el mapeo ordenado y marca el primer audio
  como predeterminado. Se mantiene la lista simple con pistas multiplexadas
  en los segmentos TS, a diferencia del grupo HLS con lista maestra
  detectado en el EXE. No se corta la lista a cuatro pistas. Con más
  de 32 declaraciones o formato ambiguo se conserva el mapeo opcional
  para evitar una reconstrucción parcial.

Pruebas y pendientes
---------------------

Ejecutar desde la raíz con el SDK .NET 8.0.428, Python, FFmpeg y FFprobe
de :doc:`/quality/recovery-verification`::

   python3 -B .agents/tools/languages.py
   python3 .agents/tools/audio.py
   python3 .agents/tools/deadline.py

El primer ensayo compila los métodos C# extraídos con Roslyn en un programa
temporal, ejecuta siete casos de clasificación y mapeo, y verifica que el
sondeo cancelado o sin archivo regrese al mapeo opcional. El ensayo de
diez pistas cubre empates y conservación más allá de la cuarta. Luego
genera MPEG-TS bilingüe con tonos de frecuencia conocida, sondea con
FFmpeg y aplica el mapa producido a la ruta libx264. FFprobe y la medición
de frecuencia por pista comprueban identidad y orden. El segundo ensayo
conserva el contrato sin información de sondeo. El tercero usa un doble
para el sondeo al aislar los reintentos, sin medir su costo real.

.. literalinclude:: ../../research/runs/languages.log

El sondeo supone que el orden de pistas no cambia entre dos aperturas
del origen. Implica una lectura adicional, que podría no ser viable en
fuentes de un solo uso. Falta comprobar en Windows la cancelación real
durante la lectura, los costos de transcodificar muchos audios y los
formatos de diagnóstico de otras versiones de FFmpeg. La compatibilidad
con la lista maestra histórica queda pendiente. No hay prueba en Roku.
