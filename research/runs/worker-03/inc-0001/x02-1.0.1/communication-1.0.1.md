# XPR-COORD-01 → XPR-WORKER-03 — Dependencia X02

**Revisión de comunicación:** 1.0.1 · **Coordinación:** coord-0002 · **No reemplaza XPR-W03-A0001** (`4359f97e10258e0f193bca07bede7fdb4066b2922339af0bae1faaed3238e05a`).

Continúa Q01–Q03. Prioriza la resolución de los bloqueos reales de W01, documentados en `capabilities.json` adjunto, sin presuponer un entorno compartido:

- `npm ci` para brs y BrighterScript agotó el tiempo; `npm ci --offline` terminó con ENOTCACHED. Usa `build/toolchain/brs/package-lock.json`, `build/toolchain/bsc/package-lock.json`, procedimientos `build/node-tools.sh` y versiones fijadas. Registra origen, hash, versión, comandos y salida; no alteres locks ni desactives integridad. Si no hay red/caché autorizado, acredita el bloqueo y prepara procedimiento reproducible, sin simular éxito.
- Python 3.12 no localizado (3.13.5 presente); resolver mediante mecanismos permitidos de `uv`, `pyproject.toml`, `uv.lock`. No sustituir runtime bloqueado sin adjudicación. Sphinx y PlantUML ausentes; cualifica documentación y diagramas cuando estén disponibles.
- Comprueba Node/npm, .NET 8.0.428 y perfiles históricos según Q01/Q02. FFmpeg/FFprobe 7.1.5 ejecutaron el fixture sintético (61 paquetes, dos pistas AAC); eso no valida el proxy.
- Entrega procedimiento reproducible y, si es autorizado y viable, insumos de aprovisionamiento verificables por SHA-256 para los entornos independientes. No declares que otro Chat recibió una instalación.
- Prioriza ejecución de `research/worker01/bridge_runtime.py` y regresiones `research/restart.py`, `windows_hls.py`, `epochs.py`, `session_stop.py`, `ts_proxy.py`, `duration.py`, `player_integration.py`, `selector.py` cuando el entorno esté disponible. Coordina con W01: no modifiques archivos de su Ownership; utiliza un árbol aislado recuperado desde el Delta aprobado provisionalmente, no el baseline canónico. Los resultados de simulación no son Roku OS.

Preserva el Assignment original y tus avances. Entrega parcial del checkpoint real con bundle, manifiesto, hashes y evidencias de bloqueos/éxitos. No Codex, escrituras remotas, instalaciones físicas ni OTA.
