# Roku físico: seguimiento dirigido

Sólo cubre la demora de HLS sin audio, audibilidad en HLS/TS y presentación
SubRip. No repite la aceptación visual ya registrada. No contiene Portal,
OTA ni código productivo. El servidor es infraestructura de laboratorio.

## Preparación

1. Extraiga en una carpeta nueva. Compruebe el SHA-256 del ZIP recibido.
   Corra `python -B verify_kit.py` y `python -B verify_server.py`. Use
   Python 3.14.3 (aceptado por Dirección para el servidor) o 3.12+.
2. Use LAN aislada y sin acceso exterior. Sustituya las IP de ejemplo por
   las de su equipo y del Roku. Permita el puerto sólo desde ese Roku.

       python -B serve_lan.py --bind 192.168.10.20 --client-ip 192.168.10.30 --port 8765 --trace http.jsonl
       python -B build_channel.py --lan-ip 192.168.10.20 --port 8765 --output diagnostico.zip

   Instale manualmente sólo el canal de diagnóstico autorizado. No comparta
   el ZIP ya configurado: contiene la dirección de su laboratorio. No
   cambie el canal productivo. Detenga el servidor y retire la regla
   temporal del firewall al terminar.

## Medición y criterios

- **ROKU-LAN-HLS-VIDEO / ROKU-LAN-HLS-AV:** ejecute cinco pares alternados
  (AV → video y video → AV). Ambas listas son directas, sin master ABR:
  idénticos video, PTS/DTS, PCR y tamaños TS; cambia la señalización y
  presencia de AAC. Conserve también los intentos inconclusos. Al cambiar
  de caso espere a que el anterior termine y el nodo deje de detenerse.
  Anote el primer cuadro visible con cronómetro de operador; no lo
  sustituya por `FIRST_PLAYING` ni `FIRST_PROGRESS`. Capture por intento
  ambos hitos, la duración observada, cortes y solicitudes HTTP con
  rangos. Si no inicia al llegar a 210 s, marque tiempo agotado y salga.
  Es un límite del diagnóstico, no un requisito de desempeño.
  Un resultado no concluyente o un síntoma reproducido no cierra el
  hallazgo. Para evaluar repetibilidad, conserve orden y resultados de
  los cinco pares, no sólo los promedios.
- **ROKU-LAN-HLS-AV / ROKU-LAN-TS-AV:** con volumen habilitado, confirme
  que se oye el tono sintético de 440 Hz. Registre audible, inaudible o
  no verificable por caso. Inventario o selección de pista no son
  prueba de audibilidad. HLS AV y TS incluyen una señal no silenciosa
  confirmada con FFmpeg. El caso TS mantiene inferencia de formato.
- **ROKU-LAN-SUBRIP:** active subtítulos en Ajustes y la pista diagnóstica.
  Registre si se vio «DIAGNÓSTICO A» (0.5–2.5 s) y «DIAGNÓSTICO B»
  (3.0–5.5 s), y el modo de subtítulos. La descarga 200 y una pista
  listada no acreditan texto visible. Este caso no verifica el overlay
  productivo ni SrtTask.

`http.jsonl` contiene tiempo UTC en ms, duración de atención, nombre fijo
del recurso, estado, rango y bytes enviados por el servidor. `0` indica
que la escritura se interrumpió, no un estado HTTP. Correlacione con
`START` por hora UTC y orden; los relojes pueden tener desfase. No
incluya líneas ajenas a `XPR_DIAGNOSTIC` de la consola Roku. Los dos
hitos del nodo no son una medición automática del primer cuadro.

## Entrega privada

Copie `native-results-template.json` a `native-results.json`. Registre
modelo comercial y versión/build, revisión de fuentes del kit desde
`source-revision.txt`, ambos SHA del canal y kit según el acta, y el SHA
de `media-manifest.json`. En `attempts` anote el orden, los ms de los hitos,
el primer cuadro y, si aplica, el tono audible o subtítulo observado.
Use `REVIEW` si queda evidencia pendiente. En `evidence` refiera los
archivos de texto depurados (consola, HTTP); no incluya fotos, video,
direcciones, SSID, números de serie, MAC, credenciales o rutas privadas.

    python -B pack_roku_results.py native-results.json roku-followup-results.zip

Devuelva sólo el expediente de resultados depurado. Los cuatro casos
están NOT_RUN al entregar el kit. La adjudicación es independiente.
