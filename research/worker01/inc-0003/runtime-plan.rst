Cualificación de fuentes productivas
====================================

El arnés ``prepare_runtime.py`` recupera OnControlChanged desde la baseline
histórica y el padre local, reutiliza el MOCK anterior sin editar la rutina y
prepara dos programas comparables. Recupera además RunVodDur y VodPtsSeconds
reales para distinguir muestras de igual longitud/PID y ETag diferente.
La lectura HTTP y extracción PTS se sustituyen por stubs en ese arnés: no
prueba I/O, ParsePTS ni If-Range. El valor 90 representa una estimación en
el caso de control, no una duración exacta. El caso de mezcla espera que no
se publique duración; el de cancelación espera cero. El código de producción
no cambia hasta obtener un RED discriminante. Los programas generados y sus
oráculos se identifican en runtime-generation.json. Los dos blobs candidatos
coinciden con la referencia integrada; no se ejecutaron con brs.

Ejecutar desde el árbol de W01 con brs 0.45.0 cualificado::

    python -B research/worker01/inc-0003/prepare_runtime.py /ruta/nueva \
        --brs /ruta/cualificada/brs \
        --integrated-repo /ruta/integrada/repo \
        --integrated-ref d5c0b414dfb458c19c5f3748b28f88cf7ff7ed6c

Un error de compilación o del arnés no es RED de comportamiento. Revisar
resultados por caso, versiones y logs; ningún simulador acredita Roku OS.
En el siguiente lote, sin duplicar las implementaciones de los arneses:

* R01: ejecutar restart.py, windows_hls.py y epochs.py sobre ManifestProxy
  real con orígenes sintéticos; preservar indistinguibilidad. No introducir
  un epoch supuesto ni contabilizar ventanas históricas como nuevas.
* R03: ejecutar ts_proxy.py y player_integration.py con fuentes reales;
  reutilizar fixture anterior y verificar PMT/CRC, fragmentación, retiro y
  dueño de recursos. Listener, DNS/Connect, STOP y backpressure de Roku
  requieren evidencia adicional específica; no se observaron aquí.
* R04: ejecutar duration.py existente y el nuevo caso dirigido; extender
  la comprobación HTTP real de inc-0002 a ReadVodRange/FetchVodRange
  con adaptadores controlados. El ETag no acredita continuidad PTS.
* R05: ejecutar player_integration.py, selector.py y el callback de pistas;
  distinguir identidad de nodos simulados de eventos reales de SceneGraph.
  Mantener manualAudioSet y selección audible como obligación no cerrada.

X02: se recuperó el procedimiento offline de W03 como archivo separado,
pero no los Deltas originales ni distribuciones reales adjudicadas. W03
reporta cero distribuciones reales recibidas y prueba offline sintética.
No se repitieron instalaciones; falta brs 0.45.0 y bsc 0.73.9, además de
Python 3.12 y las herramientas documentales. W03/Coordinación deben entregar
lotes autorizados originales, versiones, manifiestos y licencias; verificar
localmente SRI/SHA y hacer smoke tests. No usar otro runtime como sustituto.
