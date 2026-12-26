# Integración local posterior a Roku-only 0006

Los dominios `example.invalid` se conservan sólo como dobles. Estas
pruebas usan un servidor efímero ligado a `127.0.0.1`, FFmpeg con
patrones sintéticos y silencio (AAC), y rutinas BrightScript productivas.
Ejecutar desde la raíz con brs 0.45.0 y BrighterScript 0.73.9:

```sh
python -B tests/roku/run_http_codec.py --brs brs
python -B build/roku-only/hls/run_fmp4_range.py --checkout "$PWD" --brs "$(command -v brs)"
python -B build/roku-only/hls/run_mixed_media.py --checkout "$PWD" --brs "$(command -v brs)"
python -B tests/roku/run_subtitle_loopback.py --brs "$(command -v brs)" --revision 0456d24
python -B build/roku-only/run_item_error_followup.py "$(command -v brs)" "$(command -v bsc)"
```

- MPEG-TS: HTTP parcial con AVC/AAC, HEVC/AAC y AAC solo; se clasifica
  la PMT productiva, no la capacidad del dispositivo. Se distinguen
  transporte parcial, recurso inexistente, rango inválido y prefijo corto.
- Master HLS mixto: el selector BrightScript de 0006 elige AVC/AAC
  pese al orden de HEVC; sin alternativa compatible no descarga segmentos.
- fMP4: deriva exactamente de las fuentes empaquetadas 0006 y comprueba
  delegación al origen, rangos de inicialización y fragmentos, reconstrucción
  por bytes y decodificación externa. No acredita decodificación Roku.
- SRT: transporte real, análisis/render productivo y secuencia de
  posiciones con retroceso. La posición es inyectada: no se reclama
  ejecución del temporizador, del transporte Roku ni del seek nativo.
- Catálogo: una solicitud vieja no publica errores en otra categoría o
  serie. Sólo se aplica una respuesta de episodios; el error vigente se conserva. Corrección posterior a 0006:
  no cambia el ZIP entregado ni cierra la cualificación física.

Las bitácoras son expedientes y no se suman a las campañas de casos.
El proveedor, la reproducción física, la navegación SceneGraph en
dispositivo y la autonomía con PC apagada conservan estado pendiente.
