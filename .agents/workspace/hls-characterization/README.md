# Evaluar reinicios y despacho implícito

Actividad hls-characterization · XPR-EXEC-03 desde 497e95b4f834b026110015219031afe35a325976. Estado parcial con evidencia preservada.

Objetivo y alcance del ensayo local · Evaluar reinicios y despacho implícito. Autoridad en doc/engineering/reach.rst. Inventario en manifest.json. Desde la raíz con build/env.sh activo ejecuta `python3 -B .agents/tools/restart.py`.

## Frontera

Nueve transiciones válidas. De 29 rutinas se comprobó un despacho virtual. Se descarta inferir equivalencia completa de esta evidencia. Véase findings/result.md. Siguiente tarea de hls-characterization · Distinguir reinicio y retraso en el mismo origen. Dependencias en manifest.json. Las pruebas físicas y la distribución permanecen fuera del alcance.
