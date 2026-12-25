# C06: selección HLS sin dependencias externas

Se inspeccionaron las dos copias autorizadas de Playlet 0.48.11; ambas
tienen SHA-256 02a5a487d788aeecdbf9611cd994ff2bc290468f824faca2f4c8df6219a184ca.
No se incorporó código ni dependencias de Playlet al canal.

- **CodecCapabilities**: preguntar al dispositivo. Aquí se conservan
  separado soporte general, por contenedor HLS e indeterminación.
- **DashManifest** (CreateFormatGroupings, FilterVideoGroups,
  HasPlayableVideoGroup y FromVideoMetadata): agrupar representaciones
  reales, aplicar calidad como preferencia y no producir audio sin
  video por un filtro de calidad. No se introduce DASH.
- **VideoContentJob**: separar adquisición de origen y oferta de
  candidatos al reproductor. Aquí ProbeTask hace el análisis fuera
  del hilo de interfaz; VideoPlayer mantiene la identidad de intento.
- **HlsRouter y HttpServer**: separar master, variantes y transporte
  interno; no tratar las líneas URI de un master como segmentos.
  No se agrega servidor externo ni un nuevo canal.

Conforme a [RFC 8216 §4.3.4.2](https://www.rfc-editor.org/rfc/rfc8216.html#section-4.3.4.2),
el selector enlaza CODECS estructurado y el URI de cada variante. El
perfil Roku-only usa una hija VOD autónoma de la misma autoridad;
no hereda el query del master ni reasigna encabezados a otro host.
Los grupos alternos se conservan delegando el master al reproductor
nativo; este corte no filtra un master que requiere AUDIO, VIDEO,
SUBTITLES o CLOSED-CAPTIONS externos. Tampoco acredita la selección
nativa de TV en vivo: ManifestProxy no ingiere masters como segmentos,
y el flujo existente los deriva al reproductor nativo. La compatibilidad
por familia no promete la decodificación de todos sus perfiles.

En catálogo las etiquetas actúan como prioridad, no exclusión.
El perfil no codifica Bridge, FFmpeg, Datadog, ni una dependencia
de PC. Frente secundario ACL no se modifica.

Las pruebas permanentes ejecutan rutinas reales extraídas del ZIP,
con respuestas y eventos controlados sin credenciales ni red.
Se necesita evidencia física antes de dar por satisfechos RO-15 a
RO-18 o autonomía C06.
