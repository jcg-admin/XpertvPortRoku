# Migración semántica BrightScript: SrtTask y ProbeTask

La revisión base del inventario identifica 19 rutas opacas. Las primeras
cuatro ya se migraron con identidad de bytes, sin cambiar tipos SceneGraph
ni nombres de campos públicos:

| Tipo SceneGraph | Ruta vigente | Responsabilidad contrastada |
| --- | --- | --- |
| SrtTask | `components/Tasks/subtitle_task.brs` | Recibe y analiza SRT en cues. |
| ProbeTask | `components/Tasks/vod_probe_task.brs` | Sondea origen VOD y selecciona variante HLS compatible. |
| ManifestProxy | `components/Tasks/manifest_proxy.brs` | Compone las ventanas HLS y conserva el orden de segmentos. |
| XuperTask | `components/Tasks/portal_request_task.brs` | Ejecuta el transporte HTTP de solicitudes Portal; no interpreta credenciales. |

Los commits de movimiento sólo cambian nombres e imports. Pruebas,
documentación y evidencia quedan en otro commit. Los AS-IS antiguos y
receipts de 0006 conservan exactamente las rutas de su revisión original.
Este primer corte inventarió 15 rutas adicionales; no las contabilizó
como renombradas ni traslada resultados a otros componentes.

Desde la raíz, con brs 0.45.0 y BrighterScript 0.73.9:

```sh
python -B build/roku-only/run_semantic_stage.py "$(command -v brs)" "$(command -v bsc)"
python -B .agents/tools/roku/run_subtitle_loopback.py --brs "$(command -v brs)"
python -B -m unittest discover -s build/roku-only -p test_verify_semantic_routes.py
```

Se cotejan el inventario de empaquetado, rutas exactas, imports y cada
miembro no afectado. El recorrido BrightScript del perfil completo
recompuesto prueba subtítulos fraccionarios y variantes VOD; los resultados
se comparan antes/después, no se suman. El SRT de HTTP loopback además
comprueba posiciones, retroceso y limpieza. El transporte Roku y la
reproducción sólo se verifican en dispositivo. Por el Quality Gate no se
genera ZIP, LAB ni se solicita ejecución física.

## Segundo corte: 19 rutas con nombres descriptivos

El commit de movimiento `fe49da2` completa las 15 rutas restantes sin
cambiar los cuerpos BrightScript. El mapa único del árbol vigente es
`runtime_source_moves.json`. Los extractores seleccionan una ruta exacta
del árbol o archivo histórico elegido; no buscan por nombre base ni
aceptan rutas ambiguas. Se conserva la primera evidencia de cuatro rutas
como un corte histórico, no como una segunda población de pruebas.

La composición productiva aplica overlays sobre las rutas fijadas de
0006 y luego normaliza identidad y nombres. Sólo el árbol local
resultante se valida con Node/BSC. No se reescriben recibos ni se crea un
candidato. Los resultados de compilación y dobles SceneGraph no acreditan
reproducción física.
