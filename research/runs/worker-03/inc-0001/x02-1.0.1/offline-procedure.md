# X02 — Recepción y aprovisionamiento independiente

Conservar XPR-W03-A0001 y coord-0002. El inventario es derivado de los locks
sin modificarlos. Incluye 291 entradas npm de los dos árboles, agrupadas
por URL y SRI en 249 tarballs únicos (248 Linux x64, uno fsevents Darwin
opcional); 41 ruedas de 35 distribuciones (35 seleccionadas, seis alternativas),
cuatro binarios (SDK, net48, PlantUML e ILSpy). Las cinco huellas históricas
de ruedas y las dos huellas históricas npm se preservan. No incluye las
distribuciones anfitrionas: Python 3.12.x, uv 0.13.9, Node 24.x/npm 11.x,
strace y dependencias nativas; requieren versión exacta y huella de distribución
aprobadas. Las huellas históricas de ejecutables extraídos no sustituyen las
huellas de sus distribuciones. Windows Forms y Roku OS requieren ambientes
separados; no se adquieren ni ejecutan aquí.

## Recepción, antes de instalar

1. Dirección/Coordinación adjudica las distribuciones de anfitrión y autoriza
   adquisición y custodia. Descargar únicamente originales por las URLs
   del inventario; verificar tamaño y todas las huellas fijadas. Para npm,
   verificar SHA-512 SRI y calcular SHA-256 adicional para transferencia.
   Registrar licencia y avisos por distribución y autorizar redistribución
   antes de publicar. No descargar ni compartir extracciones privadas.
2. Publicar lotes originales con manifiesto SHA-256, plataforma, procedencia,
   versión, licencia/avisos y decisión de Coordinación. Cada conversación
   materializa los lotes en su directorio nuevo y valida de nuevo bytes y
   autorización. No intercambiar caches, node_modules ni venv completos.
3. Desde la revisión autorizada que contiene este procedimiento:

   ```sh
   x02=research/runs/worker-03/inc-0001/x02-1.0.1
   python -B "$x02/offline_inventory.py" "$PWD" --payload "$payload"
   ```

   Salida 2: no instalar. `verified_bytes_only` no acredita licencia,
   compatibilidad o ejecución. Comprobar SHA-256 del manifiesto recibido y
   ausencia de sustituciones. La prueba con directorio vacío detectó todos
   los faltantes; ningún archivo real fue recibido. El inventario se genera
   nuevamente desde el árbol autorizado antes de instalar.

## Prueba por familia (aún no cualificada con insumos reales)

- Python: intérprete 3.12 y uv 0.13.9 autorizados, entorno nuevo. Generar
  requirements desde las 35 ruedas seleccionadas, conservar uv.lock. Usar
  `uv venv --offline --python /ruta/python3.12 "$venv"` y
  `uv pip sync --offline --no-index --find-links "$payload/wheels" --require-hashes --python "$venv/bin/python" "$x02/requirements-linux-cp312.txt"`.
  Verificar con `uv pip check --python "$venv/bin/python"`; ejecutar
  `uv sync --locked --offline --no-build` por separado para cualificar la
  integración con el lock. Si falla no reportar aprovisionamiento integral.
  El mecanismo pip sync fue verificado con rueda sintética en 3.13.5/uv
  0.10.0, no en las versiones bloqueadas.
- Node/npm: en padre nuevo, verificar Node 24/npm 11; copiar los package.json
  y package-lock.json intactos a dos directorios. Sembrar caché nueva con
  cada tarball requerido mediante `npm cache add "$tarball" --offline
  --ignore-scripts --no-audit --no-fund --cache "$cache"`; ejecutar en cada
  directorio `npm ci --offline --ignore-scripts --no-audit --no-fund
  --cache "$cache"`, `npm ls --all --json`, y `brs --version` / `bsc --version`
  por ruta local. Comparar los locks byte a byte y comprobar los árboles
  instalados contra los locks. `build/node-tools.sh` crea su propia caché;
  no se afirma que consuma ésta sin adaptación posterior cualificada.
  Probado únicamente con un tarball sintético y npm 10.9.2/Node 22.16.0.
- SDK/net48: copiar originales al área XPR_TOOLS/downloads, comprobar
  downloads.sha256 y SHA-512 del SDK. Usar padre nuevo y verificar los
  binarios del compilador con compiler.sha256. Confirmar SDK 8.0.428
  y versión de Roslyn. No ejecutar EXE históricos. ILSpy queda en custodia
  privada con SHA-256 fijado en research/decompile.py y permisos restrictivos;
  ejecutar consulta de versión sólo después de instalar el SDK. No compartir
  salidas de decompilación. PlantUML: verificar SHA-256 de support.sha256 y
  ejecutar java -jar ... -testdot; después Sphinx con entorno bloqueado.
- Cierre: `build/provision.sh`, `build/toolchain/verify.py` y aislamiento sólo
  cuando esté disponible toda la cadena, sin cambiar locks. Registrar códigos,
  revisiones y rutas de las instalaciones. No asumir que otro Chat comparte
  las herramientas. Repetir recepción y controles necesarios por conversación.

## Orden de cualificación con Coordinación

1. Confirmar referencia integrada activa; coord-0002 admitió provisionalmente
   W01 inc-0001 en 92bef37282efdd8d28056841572206a8687f32d5. W02 inc-0001
   fue recibido y recuperado para inspección de capacidades, no integrado.
2. Al obtener brs y Python 3.12, ejecutar los nueve arneses del inventario
   dirigido; session_stop requiere también SDK/compilador. Distinguir
   simulación de ejecución nativa. No editar archivos de W01/W02.
3. Ejecutar análisis CIL, contratos de C# y los cuatro PE pendientes sólo
   sobre revisiones adjudicadas. Preservar reproducción ZIP del inc-0001;
   no repetirla sin cambio técnico. Ejecutar controles negativos y aislamiento.

La prueba offline sintética no habilita ninguna unidad R/D/Q. Solicitar a
Coordinación autorización de lote de custodia y confirmación de la revisión
integrada antes de construir. No sustituir versiones ni cambiar los locks.
