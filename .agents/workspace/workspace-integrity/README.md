# Detectar pérdidas e inclusiones indebidas

Actividad workspace-integrity · XPR-EXEC-03 desde 497e95b4f834b026110015219031afe35a325976. Estado parcial con evidencia preservada.

Objetivo y alcance del ensayo local · Detectar pérdidas e inclusiones indebidas. Autoridad en doc/engineering/decompilation-detail.rst. Inventario en manifest.json. Desde la raíz con build/env.sh activo ejecuta `python3 -B -m unittest discover -s .agents/tools/tests -p test_workspace.py`.

## Frontera

Once pruebas discriminan estados y cambios de identidad. Se descarta inferir equivalencia completa de esta evidencia. Véase findings/result.md. Siguiente tarea de workspace-integrity · Repetir contra cada ancestro y revisar las retiradas justificadas. Dependencias en manifest.json. Las pruebas físicas y la distribución permanecen fuera del alcance.
