Recuperación, propiedad de sesión y preparación offline
=======================================================

Pruebas de ingeniería sobre fuentes productivas, sin reproducir contenido
externo. El alcance de Windows verificado en 8f524480 no se transfiere a
estas revisiones. Roku físico, Windows multimedia y WinForms: no ejecutados.

* Vivo: `run_live_response_owner.mjs`, primero `route-red`, después
  `green`; 3 fallas iniciales, 14 controles al incorporar también las
  formas inválidas y el error tras agotarse el reintento.
  `run_live_playback_handoff.mjs green` verifica los encabezados y dueños.
* HLS: `run_manifest_large_sequence.mjs`, modos `red` y `green`, luego
  `red-boundary` y `green-boundary`. Preserva el orden exacto sobre
  2^53 y acepta secuencias representables con margen para avanzar sin
  desbordamiento. No valida todo el dominio de enteros sin signo.
* Audio: `run_native_audio_preference.mjs`, modos
  `red-ordinal-conflict` y `green`; la contradicción explícita no
  permite inferir el ordinal. Las pruebas TS no demuestran audibilidad.
* Catálogo: `run_vod_partial_page.mjs`, modo `partial-back-green`
  sobre la rutina productiva. El primer pase falla al probar Abajo;
  el siguiente conserva el foco y el desplazamiento de la cuadrícula.
* Bridge: `tests/desktop/bridge_ui_updates/replay.py`, primero en RED
  y luego en GREEN; conserva códigos HTTP y evita el aviso tardío.
  Prueba C# 5 portable con dobles y HTTP loopback separados.
* Preparación: `test_prepare_media_tools.py`, prueba de CRC sobre un
  ZIP sintético. El error deja intactas las entradas y no retiene archivos
  parciales. No se descargó ni se ejecutó el par de binarios Windows.

Los registros RED de catálogo, Bridge y preparación incluyen la salida
probatoria, sin rutas absolutas del entorno ni trazas auxiliares.
