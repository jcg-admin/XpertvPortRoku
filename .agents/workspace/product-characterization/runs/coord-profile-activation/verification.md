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
