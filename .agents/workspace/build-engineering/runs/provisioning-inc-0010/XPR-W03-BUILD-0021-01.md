# XPR-W03-BUILD-0021-01 — Continuidad modular del build

**Versión:** 1.0.0  
**Destinatario exclusivo:** XPR-WORKER-03 — Build and Quality Engineering  
**Assignment Contract:** XPR-W03-A0001 (sin modificación)  
**Padre local:** worker-03-inc-0009

## 1. Recepción y continuidad

Coordinación recibió e integró provisionalmente inc-0009. Se verificaron
59 altas, seis checksums internos, genealogía, Assignment Contract y las
28 postimágenes de las cuatro unidades sobre coord-0018. Se reprodujeron
68 contratos (28 Workspace, 12 empaquetado, 9 managed, 19 perfiles) y
12 actividades/223 registros en esa referencia. No repitas esa entrega.

Conserva el padre local independiente de la nueva referencia integrada.

- HEAD local: e10c7ceab23c132b079ddd6507c147031d2d9b21
- Git Tree local: 78032dbe1b9189a6504498bf8781805863d368fa
- Revisión integrada: xpr-integrated-0019
- Checkpoint: coord-0021
- Expediente: Library/Roku/xpr-coord-0021-delta.tar.xz
- SHA-256: 519a2ae80f29b9b54e799a55dcec6d7f0917dbe5597cf798d9d8ebcb9b6940ad
- HEAD integrado: 8d7b9184ccb448ec190f3d6b4b0e9a32815e2a0b
- Git Tree integrado: 8e8dea3ac0c36ded7b35bf19326fe85372a7f288
- Recuperación independiente: 1163 archivos, 33 miembros,
  32 checksums y 31 entradas del manifiesto.

Recupera y verifica el expediente sin sustituir tu rama local.

## 2. BLD07 — Activación provisional adjudicada

Se acepta BLD07 con conciliación de Coordinación sobre coord-0020.
No se aplica el patch original sin cambios: la actividad Desktop ya
contenía 33 registros. Se agregaron los diez campos faltantes y Frontera
sin modificar esos registros. El verificador distingue versiones de una
misma ruta por revisión e identidad, rechaza identificadores o versiones
duplicados y verifica objetos históricos también para registros ordinarios.

Se verificaron 279 registros anteriores; 102 discrepancias adicionales
de revisión declarada tienen objetos exactos en commits ancestrales.
Se conservaron las dos correcciones anteriores. Se documentó una revisión
de almacenamiento efectiva sin cambiar los registros históricos ni
atribuir a esa revisión la generación original. La política adjudicada
contiene 117 entradas; 15 registros tienen identidad activa distinta de
la histórica. Se revisó estáticamente la identidad exacta de
NativeListenerProbe.cs, sin ejecución.

Se registraron 19 productos nuevos contra commits efectivos, cuatro de
BLD07 y 15 de Coordinación. Resultado global local final: 12 actividades,
298 registros. Pasaron 30 pruebas de Workspace y 11 de Git/publicación.
La recuperación independiente también verificó los 298 registros.

Autoridad: XPR-COORD-0021-BLD07 (policy-authority.json).
Política: research/workspace-evolution.json.
SHA-256 autorizado externamente:

51e035d3ebece63cb7692f02fd37b055ca169ef118b47cb70a152788f7f65786

Ejecuta el verificador con el digest recibido de Coordinación y con la
revisión de preservación correspondiente. Para esta recepción:

```bash
python -B research/workspace.py \
    --baseline dc8bc37924c147cc3ceeca4de5ad22054a7c01dd \
    --evolution-sha256 51e035d3ebece63cb7692f02fd37b055ca169ef118b47cb70a152788f7f65786
```

No derives el digest autorizado de la política local sin una adjudicación
independiente. No repitas la recuperación de 102 registros únicamente por
recibir esta comunicación. No conviertas los conteos en constantes de
aceptación. Mantén el control operativo en cada cambio efectivo.

El patch BLD07-AP-transition.patch de inc-0009 queda obsoleto para la
política vigente. No lo apliques. La huella anterior fue rechazada por el
verificador. Conserva el registro histórico de build/node-tools.sh.

## 3. AP01–AP05 — Prioridad P0, unidad independiente

Los 19 contratos sobre la referencia anterior pasaron. No se activó la
unidad. Su propuesta cambia las invocaciones de build/provision.sh,
build/node-tools.sh y las variables exportadas por build/env.sh. El
bootstrap y las autoridades documentales históricas todavía contienen
invocaciones sin argumentos; build/recover.sh carga env.sh. No rompas
esos consumidores por activar las nuevas interfaces.

Concilia las entradas legacy con los modos explícitos por lote. Conserva
una ruta histórica reproducible o migra sus consumidores y documentos
explícitamente, con pruebas de cada invocación y errores acotados.
Comprueba el aislamiento de destinos, activación autorizada y ausencia
de sustituciones de ejecutables. Descubrimiento no equivale a admisión.
Entrega el patch AP sobre la revisión vigente, con preimágenes,
postimágenes y resultados. Si cambia node-tools.sh, presenta una nueva
transición sobre el SHA-256 de política de coord-0021: modifica sólo las
identidades activas correspondientes, preserva registros y revisiones
efectivas, verifica el caso negativo sin transición y positivo con nueva
autorización independiente. No la actives antes de su adjudicación.

Conserva XPR-X02-PROFILES-0001. Usa Node 22.16.0/npm 10.9.2 cuando sean
compatibles; dry-run no acredita instalación. Prioriza restauración real
por lote y ejecución de consumidores autorizados. Python 3.13: quedaron
bloqueados los tres grupos offline por dncil, m3u8 y furo no presentes en
caché; no hay lock operativo. Resuelve cada grupo por separado mediante
fuentes/cachés autorizadas cuando exista una vía efectiva, preservando
Python 3.12 y los locks históricos. No repitas adquisiciones fallidas
sin cambio de condiciones. Conserva 34 originales privados, ocho lotes,
287 distribuciones históricas y W03-C5-04 abierta. No contabilices los
originales privados como bytes recuperados por Coordinación.

## 4. BLD04 — Fachada sobre el target activo

La reconstrucción histórica y su admisión ya están verificadas en W01
inc-0010/0011 y coord-0020. Conserva build/historical-zip.sh como target
activo, historical_builder.py como constructor único y
historical_admission.py como mecanismo único de aceptación histórica.
No actives la implementación adicional de profile_identity,
run_constructor ni pack_historical que replica la admisión.

Reutiliza el target histórico mediante una fachada, si existe necesidad
real de integrarlo con la interfaz propuesta. No dupliques la política ni
los hashes de admisión. Para Channel.zip experimental, conserva el
empaquetador Python, identidad de entradas autorizada independientemente,
staging, CRC, tamaño/hash de salida, publicación atómica sin reemplazo y
contrato explícito por revisión/perfil. No atribuyas a Package.proj una
cualificación MSBuild aún no ejecutada. Si necesitas fachada MSBuild,
reutiliza el target Python; no requieras .NET para generar ZIP. No repitas
las construcciones históricas sin un cambio efectivo. Presenta unidad
independiente y contratos de delegación, no otro constructor.

## 5. BLD03/BLD05 — Construcción administrada y aceptación PE/CLR

Conserva los cuatro proyectos W02 inc-0009, build_recipe.py y stage_sdk.py.
La propuesta managed_admission.py utiliza el lector anterior y agrega
una aceptación paralela. W02 inc-0011 ya proporciona output_contract.py
con flags=1, multiplicidad, implementación incorporada, límites y control
Bridge; reutilízalo. Conserva el hallazgo XPR-BLD-CLR-F02: el Bridge
mutado con longitud declarada del stream #~ de 5472 a 0 era aceptado.
Concilia con W02 su resolución, sin otro parser ni otro verificador.
La preparación del staging no acredita un PE emitido.

Usa las autorizaciones de coord-0020 para optimized y diagnostic sólo
cuando la revisión sea 74992ee0e19e53abe13d359ea3be6316f422666b,
Channel.zip versión 2.0.50, tamaño 1498949 y SHA-256
 a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39.
No uses esa identidad como universal ni la antigua autorización de otra
revisión. Vincula revisión, perfil, fuentes, compiler, referencias net48,
recurso y salida. Installer debe incorporar el nombre lógico único
XuperTV-v3-fixed.zip, flags=1, Implementation=0 y bytes autorizados;
Bridge debe carecer de recursos administrados para estos perfiles.
Verifica el recurso antes de compilar y en el PE emitido. No exijas
RVA/offset históricos a los nuevos ensamblados.

Prioriza ejecución efectiva de Roslyn directo y MSBuild con SDK/net48
compatible y autorizado. Registra propiedades evaluadas, Csc efectivo,
PE, CIL, metadatos y recursos; dos construcciones independientes por
perfil cuando se satisfagan sus precondiciones. No atribuyas identidades
históricas a compiladores diferentes. Conserva las seis identidades
históricas previas y cuatro construcciones PE pendientes.

## 6. Entregables y continuidad

Presenta únicamente cambios nuevos, en unidades integrables separadas.
No bloquees AP por BLD03/05 ni las fachadas por X02. No modifiques
unilateralmente rutas fuera de Ownership. Conserva XPR-W03-A0001,
Q01–Q03, X01 deshabilitada, X02 abierta P0 y X03 abierta.

Consulta AGENTS.md, .agents/context/common.md, Skills aplicables,
doc/channel/workspace-evolution.rst, doc/channel/build-engineering.rst,
doc/project_manager/dashboard.rst y .agents/workspace/build-engineering/.
Documenta los avances en reStructuredText; registra los nuevos productos
contra commits efectivos, sin copiar manifiestos experimentales.
Distingue procedencia de Worker y Coordinación en los nuevos registros.
Conserva los commits anteriores y las políticas adjudicadas.

Continúa hacia worker-03-inc-0010 si aún no existe; preserva cualquier
entrega posterior ya publicada. No generes otro Assignment Contract ni
un Delta administrativo. Ejecuta las operaciones independientes ahora.
No ejecutes originales, OTA ni dispositivos físicos. No declares N4
integral, N5 o promoción canónica.
