# Verificación local de perfiles recuperados desde Git

Los dos encargos independientes cargaron sus definiciones y procedimientos
en `5cd8f5e9c6932888942870fd8f3822a9e609d695` con `git show`, sin
heredar conversación. La base contiene 11 perfiles dentro de cinco roles
y 18 Skills (nueve previas). No se configuró carga automática por proveedor.

## XPR-PROFILE-VIDEO-01

- Perfil: `.agents/roles/roku/video-engineer.md`.
- Skills leídas: `scenegraph-lifecycle`, `roku-native-playback`,
  `test-driven-development`, `media-format-analysis` y `git-workflow`.
- Reserva: ninguna ruta productiva. Extracción de objetos Git y bitácoras
  aisladas; alcance `VideoPlayer.brs` y sus pruebas dirigidas.
- Node 22.16.0 y brs 0.45.0; desde el árbol de esa revisión:
  `node build/roku-only/node/run_terminal_video_renewal.mjs xupertv-roku "$BRS" green`,
  luego `handoff` y `context` en lugar de `green`;
  `node build/roku-only/node/run_direct_vod_retry.mjs xupertv-roku "$BRS"`.
- Conteos: 13/13, 17/17, 19/19 y 6/6; los primeros tres se solapan.
  Segunda corrida: código cero y salidas iguales por bytes.
- Límites: dobles de SceneGraph. No atribuye un evento al productor
  anterior después del cambio de contexto en un nodo reutilizado.
  Hardware, renderer nativo, imagen y audio: NOT_RUN.
- Relevo: instancia temporal terminó y devolvió comandos y huellas a
  Coordinación; ninguna ruta productiva queda reservada.

## XPR-PROFILE-BRIDGE-01

- Perfil: `.agents/roles/desktop/bridge-engineer.md`.
- Skills leídas: `bridge-session-verification`, `artifact-qualification`
  y `git-workflow`.
- Reserva: ninguna ruta productiva; replays con salida aislada.
- Linux x86-64, Python 3.12.16, SDK 8.0.428, runtime 8.0.34,
  fragmentos C# 5 con dobles.
- `python3 -B tests/desktop/d02_reused_sid/replay.py "$SDK" "$OUT/reused-sid"`
  8 PASS; `python3 -B tests/desktop/d02_late_segment/replay.py "$SDK" "$OUT/late-segment"`
  19 PASS. Dos salidas cero. Se verifica retiro, sucesor intacto y
  liberación fuera del bloqueo.
- Límites: no se construye el producto ni se ejecuta Windows, net48,
  FFmpeg real o Roku. Los resultados no se agregan a Stage 2.
- Relevo: instancia temporal terminó, sin reservas pendientes.

## Procedencia de la adaptación

- [Agent Skills](https://agentskills.io/specification): YAML mínimo y
  recursos cargados sólo cuando aportan valor.
- Qwen Code: [test-engineer](https://github.com/QwenLM/qwen-code/blob/main/.qwen/agents/test-engineer.md),
  [bugfix](https://github.com/QwenLM/qwen-code/blob/main/.qwen/skills/bugfix/SKILL.md),
  [structured-debugging](https://github.com/QwenLM/qwen-code/blob/main/.qwen/skills/structured-debugging/SKILL.md)
  y [docs-update-from-diff](https://github.com/QwenLM/qwen-code/blob/main/.qwen/skills/docs-update-from-diff/SKILL.md).
  Se retoma el reparto entre misión, procedimiento y herramienta;
  no se copiaron configuraciones ni automatizaciones.
- Library, Modern Agent, lección 14, líneas 279–352 y 435 en adelante:
  RED observado, depuración por hipótesis y evidencia antes del cierre;
  lección 16, líneas 242–305: instancia y contexto separados.
- Library, LLM Architect, lección 09, líneas 302–385: rondas acotadas
  con verificación separada. Thyrox,
  `thyrox-anexo-coordinator-swarm-sin-claude.md`, secciones 4, 6 y 7:
  tarea, ejecución, permisos de trabajo y relevo son cosas distintas.
  Se consultaron los cuatro originales; no se copiaron al repositorio.

La validación estática comprobó metadatos YAML y nombres de las 18
Skills, enlaces locales de los perfiles y los nueve archivos nuevos
con `quick_validate.py`. No se ejecutó el validador `skills-ref`.

## Segunda ronda: nueve perfiles que faltaban

Cada fila corresponde a una instancia distinta, iniciada sin historial
heredado y con el encargo acotado. Las nueve leyeron `AGENTS.md`, el
[contrato](../../../../context/assignment-template.md) y el perfil en Git
`e4fd7e5fe35327f122d25a7dd085e6af22037b1b`, así como los procedimientos
enlazados que aplicaban. Se ejecutaron en dos tandas de capacidad mientras
seguía la ingeniería de producto. No fueron nueve procesos permanentes
ni nueve rondas de cualificación. No se reservaron rutas productivas.
Al terminar, las instancias entregaron su resultado a Coordinación;
Calidad conserva la comprobación independiente cuando corresponda.

Los comandos se ejecutan desde copias mínimas de la revisión. Para Roku,
`$BRS` identifica brs 0.45.0 y `node` es 22.16.0. Para Desktop,
`$SDK` es .NET SDK Linux 8.0.428; `$OUT` y `$REFS` representan
salida aislada y referencias net48 fijadas. Cada población se registra
por separado; no se suma a las campañas C06 o Windows.

| Encargo / perfil | Procedimiento aplicado | Comando o control efectivo, por población | Resultado |
|---|---|---|---|
| XPR-PROFILE-MEDIA-01 · Roku Media | reproducción nativa y caracterización | `node build/roku-only/node/run_manifest_group_handoff.mjs xupertv-roku "$BRS" green`, y equivalentes `map_native` y `mixed_groups` | 3/3, 4/4, 3/3; salidas 0 |
| XPR-PROFILE-AUDIO-01 · Roku Audio | reproducción nativa y TDD | `node build/roku-only/node/run_native_audio_preference.mjs xupertv-roku "$BRS" green` y `run_ts_audio_roster.mjs` con los mismos argumentos | 19/19, 12/12; salidas 0, sin prueba de audibilidad |
| XPR-PROFILE-NETWORK-01 · Roku Red | recuperación de red y TDD | `node build/roku-only/node/run_codec_portal_policy.mjs "$BRS" xupertv-roku/components/Tasks/CodecProbeTask.brs foreign-green`; `node build/roku-only/node/run_portal_retry_rearm.mjs "$BRS" xupertv-roku/components/MainScene.brs duplicates` | 19/19 y 9/9; salidas 0, con dobles |
| XPR-PROFILE-PORTAL-01 · Roku Portal | recuperación y caracterización | `node build/roku-only/node/run_portal_activation_code.mjs "$BRS" xupertv-roku green` | 7/7, salida 0; activación sintética |
| XPR-PROFILE-CATALOG-01 · Roku Catálogo | TDD y caracterización | `node build/roku-only/node/run_vod_partial_page.mjs "$BRS" xupertv-roku/components/HomeScreen.brs malformed-later-green` y `identity-green` | 55/55 y 3/3, salidas 0 |
| XPR-PROFILE-SCENEGRAPH-01 · Roku SceneGraph | ciclo de vida y TDD | `node build/roku-only/node/run_pin_error_focus.mjs "$BRS" xupertv-roku/components/HomeScreen.brs reset-green` y `green` | 8/8 y 6/6, salidas 0; foco modelado |
| XPR-PROFILE-BUILD-01 · Build | cualificación de artefactos y Git | `node build/roku/compile_sources.mjs --toolchain "$BSC"`; `node --test build/roku/compile_sources*.test.mjs` con `XPR_BSC_TOOLCHAIN` | 122 entradas en análisis; 9/9 pruebas, sin paquete, staging o deploy |
| XPR-PROFILE-QUALITY-01 · Quality | caracterización y cualificación | `python3 -B tests/desktop/d02_reused_sid/replay.py "$SDK" "$OUT/control"` y mutante en otra salida | control 8/8, salida 0; mutante retiró la comparación de época y falló en STOP, salida 250; no ejecutó los restantes |
| XPR-PROFILE-DOC-01 · Documentación | documentación desde Git y Git | `git diff --check`, enlaces con `git cat-file -t`, contraste de Stage 3 y replays de sesión y listener | 23/23 sesión portable, 9/9 loopback Linux; ambos arneses `COMPILED_NOT_RUN` contra net48; recibo 1/1 |

Huellas de referencia para repetir y contrastar los resultados:

- Media, groups: `3c00e0ca4f2724a3f9884fc1760431e55dde41161c33d39a8727a33ecbbba718`;
  map: `d300476e457fb1dd2f9f0ac131970412996c448d9ac276170161fafa4f462f56`;
  mixed: `852535345ef039f4fecacafe6980b0ffdee247b9bbf4b90aab498d6e1fe6cf21`.
- Audio, preferencia: `5420f5641f82d1734296080423cc3764094b11b7c466a78960ee88cc7658335b`;
  TS: `8b3a6d909d8eb116e5de9e50ca090d35bd00c414874a596c13e6d0703e7db2cb`.
- Red, transferencia: `f0116253f76457a02cd9019ecc678848551dcfaa36e8697131b0d186b7165428`;
  rearme: `65c8b03ae06f91f426c5dd4fd538f0d76a7f36722abbfb5f9f810c56460ed398`.
- Portal, activación: `5d947228494d5e21927b163ca81a3e71618dd582d949ca85d3500f4dcef0a009`.
- Catálogo, página malformada: `200d544f82243e0a5c3a881c338ca1fa179af8481d7b41630bc838939b791b86`;
  identidad: `027ae73d9c0421ea3f18ccfa3e849cdc70d785d810c33548919f5bc61f36729b`.
- SceneGraph, reset: `85b61d81ce147048380166435080f08757e381aad8047c03e2759f13d2130a1c`;
  cierre: `38faa246cb049114a2e55feeb5b708cc88b894bc6c6bef0348c718dd3074faa5`.
- Build, entradas: `0e61b28b475590e540b1b6944fa4405ee4442be61ea47cb48f1c4f5a0abf9725`;
  recibo de compilación de fuentes: `2a37f8bdb780400c3d5e82cf8c5facb1d2309c6dd9e9b826ec334e2191767bbd`.
- Quality, control: `5b3308c9efcc159909be7c152734c829fcdf62a596d76bcd1b6dced88877bbbc`;
  mutante: `8823a310065fe38764ca4816bcb5e0c3cd59e1bbce0d9f216b9427cc43b0eb09`.
- Documentación, declaraciones compiladas del arnés de sesión:
  `d46fe77ab1ab6478023551b02baddd39eefaa75027bbaa23d2163cee0be984ca`;
  archivo del fixture: `bbc17801764cd847d874762711d27bc42f80ffddb7b781abda5e6932ae73122a`.

Verificados los **11 perfiles** contando Video y Bridge de la primera
ronda, no todas las combinaciones de sus Skills. La ejecución no dependió
de configuración de Qwen, Claude o Codex en el repositorio. Ninguna de
estas activaciones acredita Roku físico, Windows nativo, Portal/CDN real,
ni libera C06, Quality Gate o BLD07.
