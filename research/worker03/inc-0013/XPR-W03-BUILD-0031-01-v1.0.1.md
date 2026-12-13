# XPR-W03-BUILD-0031-01 — Continuidad no bloqueante de Build and Quality Engineering

Versión 1.0.1 · 13 de diciembre de 2026

Revisión correctiva de las reglas de continuidad (LE-01 y LE-02). Sustituye la versión 1.0.0, SHA-256 `edb7a128ae901ac639b87def22c7982be88cc977a6d1ae060e17707cd1cfa2c9`. Las autorizaciones independientes y el Assignment original permanecen vigentes; no se amplía Ownership.

## 1. Autoridad y continuidad

Conserva XPR-W03-A0001, Q01–Q03 y la genealogía auténtica.
No crees otro Assignment Contract. La recepción de inc-0012 se acepta
provisionalmente como evidencia, no como aprobación de instalación.

- Padre local: `worker-03-inc-0012`.
- HEAD local: `808c483e9977f19be8f7baaf78f83c879ceb988f`.
- Git Tree local: `3eef2d665e2cc08d7954f9d2f9217b07f6337e50`.
- SHA-256 del delta local: `656bd2fe53e201891fffa1540ba9aa0a5f8dcd539c4176d2865109cbdaa01f07`.
- Referencia integrada provisional: `xpr-integrated-0029`.
- Coordination Checkpoint: `coord-0031`.
- HEAD integrado: `21c9c8415432e9fa060618cd4348eec351a61644`.
- Git Tree integrado: `4e6214b6369f78540a16a0b32988fffae8448617`.
- Delta de Coordinación: `Library/Roku/xpr-coord-0031-delta.tar.xz`.
- SHA-256: `d872bd8a381cba05f0aef32d7a80a76d3ab010a6a53c2b448290513c16ce3cd7`.
- Padre de Coordinación: coord-0030, SHA-256 `6452b09c8c3dd2f0787f0956885030376ef3568187dc2b7d8a56716e94ca325e`.

Recupera de Library la base histórica y los dos expedientes necesarios.
Usa el recuperador del delta de Coordinación y valida su manifest,
identidades, HEAD y tree. Se verificaron 1926 archivos, 20 miembros,
19 checksums, 18 entradas de manifiesto, Git fsck y 988 registros BLD07.
No adoptes HEAD integrado como sustituto de tu padre local; las dos
líneas de historia son distintas. Conserva Ownership y las autoridades.

## 2. Adjudicaciones de la recepción

Se verificaron 33 altas, sin modificaciones/eliminaciones ni colisiones;
11 contratos aislados, 11 reejecuciones de los mismos en la integración
y 34 regresiones. Se reprodujeron exactamente los JSON Node y net48.
Node: 4807 archivos, 3 enlaces, 2379 archivos npm, 15819 extras fuera
del original, 4807 regulares escribibles por grupo u otros; las siete
bibliotecas ELF coinciden por bytes, no por procedencia demostrada.
La firma del catálogo no fue validada. Los árboles privados de la
sesión anterior no existen en Coordinación; evidencia histórica aceptada
como tal, no reproducción nueva. No restaures ni ejecutes por esta razón.

## 3. Q01: condiciones de admisión (no autorización)

Se aceptan las referencias corregidas de las propuestas v2 como evidencia
específica del anfitrión, no como autoridades. Los digests independientes
que debe adjudicar Dirección son:

- brs: `c0fd5bd9086e77664c4e38e2d234e54ae4e2f8d9e799662505611ae128b6e1e4` (176 entradas, 5 avisos).
- bsc: `063d5bc457b3d00ce94d9a40ee8d98b2e46adfb5d0849d08d9e01bcab5c2a9f1` (100 entradas, 1 aviso).
- host-provenance.json: `a73fff5fb9c9187e17ff756a16e1f81bc267f2749358b6ff6c2ee6b93d9bf7a8`.
- Solicitud estructurada: direction-decisions.json, SHA-256 `2df6803532f3be72482be2a24f8ea6a49f4db082c4194073feeba4adb59690e3`.

Conserva MIT de errno e isarray en los README originales. Los seis avisos
pendientes son buffer-alloc 1.2.0, buffer-alloc-unsafe 1.1.0, buffer-fill
1.0.0, memory-fs 0.4.1 (MIT parcial), truncate-utf8-bytes 1.0.2 (WTFPL)
y require-relative 0.8.7 (MIT). No inventes avisos ni repitas consultas
sin nueva fuente exacta. Dirección decide cada lote por separado:
uso interno, redistribución, anfitrión, instalación normal y activación.
Conserva la separación entre esos cinco permisos; no presupongas que
uno concede los otros. El gate real de anfitrión rechaza ambas propuestas
pendientes, resultado esperado. Conserva X01 deshabilitada, X02 P0,
X03 y W03-C5-04 abiertas. No ejecutes instalación normal o activación
sin autorización explícita por digest y destino. No autoautorices.

Si Dirección proporciona una autorización aplicable, valida el archivo
independiente, su SHA-256 exacto y las decisiones específicas. Comprueba
el destino nuevo y el perfil autorizado, la integridad de los originales,
locks, árbol, ejecutables, Node/npm y bibliotecas. Aísla las rutas y
permisos, preserva los controles contra modificación concurrente y prueba
rechazo de autorización ausente, digest alterado, anfitrión distinto,
entrada no admitida y activación no autorizada. No declares inmutabilidad
si no se acredita. Sólo ejecuta el caso positivo expresamente autorizado.
Mantén NODE_OPTIONS/NODE_PATH bajo los controles vigentes. Diferencia
la comprobación estática, la restauración, la instalación normal y
la activación de consumidores. No modifiques las rutas de otros Workers.

## 4. Q02: no reabrir .NET

SDK 8.0.428 y net48 1.0.3 están disponibles desde Library/Roku:

- `dotnet-sdk-8.0.428-linux-x64.tar.gz`, SHA-256
  `6f8b64ef9644b11bcab6748ebfec088d2ae4868df26204bb2354c3ada0f09cbe`.
- `microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg`, SHA-256
  `8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2`.

Receptor X02 2/2 verificado por bytes, sin permiso general de licencia ni
redistribución. Población histórica 250/287; 37 restantes. No contabilices
Node anfitrión en esa población. Conserva 4 perfiles Roslyn, 4 perfiles
MSBuild, 8 builds y restores MSBuild, 4 pares reproducibles, 682 CIL
coincidentes; PE completos distintos entre rutas. Resultados de la
revisión autorizada 74992ee0e19e53abe13d359ea3be6316f422666b.
El mutex se resolvió en coord-0030 con XDG_RUNTIME_DIR privado, existente
y accesible. No repitas adquisiciones, builds o investigación del mutex.
Nuevas compilaciones sólo ante entradas o revisión autorizadas distintas
con caso discriminante. No Windows/STA, originales ni OTA real.
No repitas resolución Python sin nueva disponibilidad de recursos.

## 5. Q03 y BLD07

Autoridad de política independiente conservada XPR-COORD-0030-BLD07,
SHA-256 `0a0f45476d125641de0b3cc5de937b4576235b776f2c42d3ec62a77b7d36f853`.
Preservación inmediata: `76c45cc50e8407ba3599149e34bb99884c890f25`.
12 actividades, 988 registros; 946 preservados y 42 nuevas evidencias.
No apliques el manifiesto experimental 670 del Worker ni modifiques
la política vigente. Dos propuestas documentales: identidades verificadas,
no activadas. Coordinación conserva la propuesta conciliada del RST en
research/runs/coord-0031/reconciled-host-provenance.rst. No edites el
índice Sphinx, tablero o Workspace común sin adjudicación de la evolución.
No repitas consumidores Roku, reconstrucciones ZIP ni restauraciones.
No afectes los trabajos dirigidos de Worker-01 ni Worker-02.

## 6. Recuperación de la ejecución interrumpida — A01 (P0)

La interfaz reportó «Conexión interrumpida. Esperando la respuesta completa».
No se presupone que el proceso siga vivo, que haya terminado ni que sus
resultados se hayan perdido. Inspecciona el entorno disponible antes de
reiniciar: HEAD, ramas, working tree, index, archivos no versionados,
procesos propios accesibles, logs, manifiestos y directorios diagnósticos.
No interfieras con procesos ajenos ni con una ejecución propia todavía activa.
Preserva las evidencias y cambios recuperables antes de efectuar operaciones
que puedan sobrescribirlos. No uses reset --hard, clean ni descartes de
archivos para conseguir un árbol limpio. Usa un clon o worktree aislado
cuando sea necesario; no dupliques la genealogía ni las tareas ya satisfechas.

Si el entorno anterior ya no es accesible, registra la limitación, recupera
inc-0012 y coord-0031 desde los expedientes publicados estrictamente necesarios
y verifica sus identidades. Comprueba si existen incrementos posteriores
auténticos y autorizaciones independientes; una propuesta no es autorización.
El candidato conjunto para coord-0032 no es la revisión integrada activa hasta
su publicación válida. No repitas la recuperación si ya dispones de evidencia
verificable y del entorno correcto. A01 es habilitadora, no criterio de cierre.

## 7. Backlog operativo ejecutable sin autorización de admisión

Las actividades A02–A07 deben seleccionarse por dependencias reales, no por
espera de Dirección. Las autorizaciones de esta instrucción se limitan a
análisis, fixtures sintéticos, pruebas aisladas, caracterización, propuestas,
correcciones locales dentro del Ownership y persistencia. No habilitan
instalación normal, activación compartida, redistribución, acceso a credenciales,
construcciones de distribución ni cambios a autoridades comunes.

### A02 — AP01–AP05: cualificación negativa (P0)

Reutiliza la implementación vigente y los contratos AP01–AP05. Inspecciona
`build/toolchain/private_node_restore.py` y las pruebas efectivas del receptor,
las propuestas v2 y el gate. Concilia con las pruebas existentes en
`research/worker03/inc-0012/evidence/test_admission_proposals.py` y los
resultados de inc-0011. No contabilices de nuevo escenarios ya cualificados.
Materializa casos discriminantes nuevos en directorios temporales con
fixtures y dobles locales, sin ejecutar un consumidor no admitido:

- Autoridad ausente, alterada, de otro lote o destinada a otro perfil.
- Separación de uso interno, redistribución, anfitrión, instalación y activación;
  comprueba que un permiso no sustituye a otro.
- Identidades de recibo, lock y árbol incompatibles; destinos o ejecutables
  distintos; datos incompletos y formatos inválidos, cuando sean aplicables.
- Rechazo sin efectos laterales en destino y ausencia de autorización derivada
  del propio documento candidato. Observa estados antes y después.

Usa documentos sintéticos explícitamente no operativos para ensayar la lógica;
no fabriques autorizaciones de Dirección ni alteres archivos oficiales. Si
algún control ya existe, busca una frontera no cubierta o justifica su
exclusión y continúa. Entrega contratos, oráculos, logs, SHA-256 y alcance.

### A03 — Procedencia y modificación concurrente (P0)

Parte de `research/worker03/inc-0012/evidence/audit_inputs.py`,
`host-provenance.json` y la evidencia histórica de árboles privados.
Caracteriza con copias sintéticas y dobles delimitados los intervalos entre
verificación y uso: sustitución de un archivo, enlace, directorio o ejecutable,
cambio de permisos y modificación entre comprobaciones. Usa barreras o
sincronización deterministas donde proceda, no carreras probabilísticas como
único oráculo. No modifiques la instalación Node/npm, bibliotecas del anfitrión,
árboles compartidos ni procesos ajenos. No ejecutes payloads externos.
Distingue detección de cambios, aislamiento, identidad e inmutabilidad.
Si la protección requiere cambios fuera de Ownership, presenta una propuesta
con preimágenes exactas y evidencia RED; continúa con otras actividades.
No declares resistencia a TOCTOU sin evidencia del intervalo correspondiente.

### A04 — Licencias y trazabilidad (P1)

Conserva los seis avisos exactos pendientes y los dos MIT ya aceptados. Usa
`research/runs/coord-0025/npm-license-inventory.json`, la disposición de
coord-0027 y `research/worker03/inc-0012/evidence/notice-followup.json`.
Implementa o amplía controles de trazabilidad: nombre, versión, lote,
identidad del original, ubicación del texto, licencia declarada y suficiencia
de evidencia. Prueba duplicados, versiones incompatibles, sustitución por un
aviso genérico, ausencia y clasificación WTFPL. No generes avisos ficticios
ni vuelvas a consultar las mismas fuentes sin un insumo nuevo. Separa
recuperación del texto y autorización de uso/redistribución. Entrega matriz
verificada y pruebas nuevas del control; no inventes textos de licencia.

### A05 — 37 distribuciones históricas restantes (P1)

Reconcilia la población 250/287 mediante el inventario histórico, recibos y
manifiestos vigentes. Identifica exactamente las 37 faltantes, su lote,
versión, dependencia, criticidad, consumidor, evidencia y condición de acceso.
Distingue original ausente, original disponible aún no cualificado y bloqueo
por autoridad. No cuentes Node anfitrión ni dupliques los 248 npm o los dos
.NET. Ejecuta un verificador de unicidad, completitud y conciliación con casos
negativos sintéticos. Prioriza los componentes que habiliten nuevas actividades.
No adquieras ni instales originales sin autorización vigente; propone la
adquisición específica cuando corresponda. No repitas adquisiciones anteriores.

### A06 — Receptor X02: cualificación negativa (P1)

Examina el receptor efectivo `research/runs/coord-0030/receive.py` y las
pruebas históricas de los lotes. Diseña casos nuevos aplicables a su contrato
con archivos sintéticos: identidad incorrecta, tamaño incompatible, lote
incompleto, entrada inesperada, duplicidad, ruta inválida o archivo truncado.
Comprueba fallo cerrado y ausencia de recibo positivo espurio. Si el receptor
no interpreta contenedores, no le atribuyas controles de extracción; documenta
la frontera y prueba el componente responsable cuando esté autorizado.
No vuelvas a descargar ni ejecutar el SDK o net48. Las pruebas no modifican
los recibos efectivos ni registran fixtures como distribuciones históricas.

### A07 — Persistencia y reproducibilidad (P1)

Conserva cada hipótesis, fixture, fuente, oráculo, salida y resultado con sus
identidades. Verifica la recuperación de los productos nuevos desde Git y
manifiesto diferencial. Usa BLD07 vigente para el estado activo; para nuevas
rutas o transiciones no autorizadas, genera propuestas exactas sin modificar
la política o verificador común. Comprueba la detección de omisiones y
alteraciones en fixtures aislados. La recuperación de un resultado previo no
se presenta como nueva prueba funcional. No generes expedientes acumulativos.

## 8. Continuous Execution Loop no bloqueante

Prioriza A02 y A03 tras recuperar el estado mínimo de A01. Si una operación
encuentra un impedimento, conserva el resultado, identifica la condición
exacta, corrige lo que esté dentro de tu Ownership y selecciona otra operación
independiente (A04–A07). No suspendas el backlog por una dependencia parcial.
En cada contrato: hipótesis, rutina real, oráculo, fixture, ejecución, resultado,
evidencia y persistencia. Si se demuestra un defecto, preserva RED, corrige
mínimamente dentro de Ownership, ejecuta GREEN y REFACTOR. Si no hay defecto,
registra caracterización satisfactoria. Distingue pruebas nuevas, regresiones
necesarias, resultados históricos y candidatos no ejecutados. No inventes RED
ni ejecutes las pruebas anteriores sin una necesidad verificable.

No termines la ejecución con recuperación, planificación, inventario de
contratos, confirmación de instrucciones o estado de autorizaciones solamente.
Si se agotan recursos o todas las actividades ejecutables, entrega los avances
realmente persistidos y la causa específica de cada actividad pendiente. No
prometas trabajo en segundo plano ni presupongas persistencia de la sesión.

## 9. Entrega y restricciones

Mantén worker-03-inc-0012 como padre local salvo avance posterior auténtico
verificado. Genera worker-03-inc-0013 cuando exista avance técnico recuperable,
incluyendo caracterización nueva, aunque no se demuestre defecto productivo.
No esperes a completar todo el backlog para persistir avances. Conserva Git
local, evidencia y manifiesto diferencial; verifica SHA-256 y recuperación.
Si existe restricción de publicación, conserva el checkpoint local y presenta
la propuesta de autorización; no lo declares integrado o publicado.
Aplica Tim Pope, las cuatro variables Git y los hooks vigentes.

No autoautorices la política conjunta BLD07 ni las propuestas brs/bsc. No
modifiques el índice Sphinx, tablero, políticas de otros Workers ni rutas
compartidas sin adjudicación. No repitas instalaciones, restauraciones,
construcciones ZIP/PE o investigaciones del mutex por razones administrativas.
No Codex, push, PR, escrituras remotas, originales ejecutados, OTA real,
Windows/STA nativo ni dispositivos físicos. X01 deshabilitada, X02 P0, X03 y
W03-C5-04 abiertas. No N4 integral, N5 ni promoción canónica.

Entrega un registro por A01–A07 con operaciones efectivas, casos ejecutados,
resultados, impedimentos parciales, alternativas ejecutadas, identidades Git,
archivos y manifiesto diferencial. No atribuyas a esta revisión de instrucción
resultados funcionales aún no ejecutados.
