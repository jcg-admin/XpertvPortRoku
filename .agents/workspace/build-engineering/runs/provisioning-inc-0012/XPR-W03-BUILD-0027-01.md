# XPR-W03-BUILD-0027-01 — Adjudicación por lote y continuidad efectiva

Versión 1.0.0 · XPR-WORKER-03 — Build and Quality Engineering

## 1. Recepción y continuidad

Coordinación acepta provisionalmente worker-03-inc-0011. Conserva XPR-W03-A0001,
Q01–Q03 y tu padre local efectivo más reciente. No repitas esta entrega.

- Último padre recibido: worker-03-inc-0011.
- HEAD: `85ee489a898a96a3712f766db85d1d3e10a35de9`.
- Git Tree: `41ce14c48b421fbf033996296d8df6efd43bba0b`.
- Referencia integrada: xpr-integrated-0025, coord-0027.
- Ruta: `Library/Roku/xpr-coord-0027-delta.tar.xz`.
- SHA-256: `10072f56a0e01638034c02f2cfb48f4bf0d20a60aac76160d7c25d0a3bb82ff9`.
- HEAD integrado: `5a982c389cec4dac49448b258f5254cdfce6db62`.
- Git Tree: `d7ae73e729893f06b4c3c6beae2d7e2ebef288f7`.
- Recuperación: 1628 archivos, 44 miembros, 43 checksums, 42 entradas de manifiesto.

Conserva cualquier incremento posterior existente. Se verificaron 89 altas, seis
checksums y las 18 postimágenes propuestas. El informe externo de verificación
fue listado, pero no pudo materializarse; la comprobación independiente del
expediente y bundle sí pasó. No se exige reconstruir el expediente por ello.

## 2. AP01–AP05: implementación integrada, autorización separada

Coordinación incorporó la implementación AP, conciliando toolchain.rst con W01
y añadiendo una corrección del aislamiento Node. No apliques nuevamente el patch
ni su transición anterior. Conserva los locks y las interfaces integradas.

Se reprodujeron 71 contratos originales y 73 en la unidad conciliada. Dos
restauraciones privadas pasaron con los 248 originales. Se verificaron brs
0.45.0 y bsc 0.73.9, Node 22.16.0/npm 10.9.2, 187/103 instancias y árboles
exactos de 2046/2643 entradas:

- brs: `3d5a5e74a85933078ba21c65ecde557d7634c252f58337f0ec1e7afca7d33eb3`.
- bsc: `aed2cae39926b5c0316bd982c3d9b12af947e01610e74b2df29691a6b83c7f77`.

Las huellas sólo autorizan comprobar esas instalaciones; no constituyen por sí
solas permisos de instalación normal ni de activación. No evalúes exportaciones
producidas por fixtures ni conviertas disposiciones pendientes en aprobadas.
No uses las rutas del anfitrión de Coordinación como rutas universales.

Coordinación reprodujo el error de doble carga de /dev/null. Conserva los dos
archivos de configuración privados distintos. No repitas los ensayos ya
acreditados si no cambia una precondición, implementación o dependencia.

## 3. Aislamiento de Node y controles de admisión

El candidato original ejecutaba npm --version y la sonda del CLI heredando
NODE_OPTIONS. Una sonda sintética que escribía un marcador local se ejecutó
una vez en cada operación. Node --version no ejecutó el módulo.

La implementación integrada depura NODE_OPTIONS, NODE_PATH y las variables
npm_config heredadas antes de las sondas Node/npm; el núcleo de restauración
reutiliza ese control y sus dos configuraciones privadas. La activación rechaza
NODE_OPTIONS o NODE_PATH no vacíos antes de ejecutar el CLI. Conserva
build/toolchain/test_node_environment.py: RED de tres fallas y GREEN 2/2.
El conjunto conciliado pasa 54 + 12 + 7 contratos en un entorno limpio.

Se reprodujeron ambas restauraciones con configuraciones heredadas incorrectas
sin nuevas cargas del marcador. Los controles de activación efímeros rechazan
preloads externos y una dependencia alterada. No se afirma protección integral
contra modificaciones concurrentes del anfitrión. No se emitió ni evaluó una
aprobación real de activación. Para ensayos positivos, elimina las dos variables
Node heredadas de la sesión. No relajes los controles por la configuración
predeterminada de un ambiente.

## 4. Autoridades por lote: precondiciones concretas

Los 248 originales permanecen verificados. No repitas adquisiciones npm.
Se localizaron 240 avisos por nombre y dos textos MIT completos dentro de los
README originales (errno 0.1.8 e isarray 1.0.0). Se aceptan esas referencias
como evidencia, no como aprobación jurídica.

Pendientes brs:

- buffer-alloc 1.2.0, MIT.
- buffer-alloc-unsafe 1.1.0, MIT.
- buffer-fill 1.0.0, MIT.
- memory-fs 0.4.1, MIT; referencia parcial en el original.
- truncate-utf8-bytes 1.0.2, WTFPL; corrige la etiqueta descriptiva MIT.

Pendiente bsc: require-relative 0.8.7, MIT.

Recupera sólo avisos exactos y atribuibles a esas versiones. Preserva origen,
revisión, texto e identidades. No inventes avisos, copyright ni permisos. Si no
existe una vía efectiva, registra la frontera y solicita disposición explícita
de Dirección, diferenciando el uso interno y la redistribución. No otorgues
aprobación jurídica ni infieras auditoría de vulnerabilidades.

El anfitrión observado coincide con los snapshots propuestos. Sin embargo,
provenance_evidence_sha256 de ambas propuestas apunta al recibo npm, que no
acredita la procedencia de Node/npm. Concilia esa referencia con evidencia
específica del anfitrión y su procedencia. Mantén la compatibilidad observada
separada de la autorización de instalación. No autoautorices los digests.

Presenta las decisiones por lote. Cuando Dirección adjudique sus autoridades,
verifica la entrada normal de instalación en destino nuevo y la activación
mediante las identidades efectivas de ese destino y sesión. No transfieras
node_modules, cachés ni paquetes originales a Git. Los aliases legacy sólo
pueden crearse cuando estén explícitamente autorizados. Mantén W03-C5-04 abierta
hasta satisfacer sus condiciones efectivas. No bloquees los consumidores
privados ya autorizados por la falta de admisión compartida.

## 5. Q03: consumidores Roku

Coordinación validó de nuevo el canal mediante bsc con salida 0, sin empaquetar,
copiar a staging o desplegar. Se conservan las evidencias W03 de nueve callbacks
(cuatro RED discriminantes) y trece invocaciones CurPos (seis observaciones con
JSON anidado inválido y siete diagnósticos de tipos). No se reejecutaron en
esta recepción. No acreditan trece PASS ni semántica Roku nativa.

W01 inc-0013 y coord-0026 ya resuelven la capa de observación de audio en su
alcance aislado. No desarrolles otro arnés equivalente ni modifiques sus
fuentes. Presenta a Coordinación sólo referencias e incompatibilidades nuevas
para conciliarlas con W01. X01 permanece deshabilitada; L01–L07 conservan sus
precondiciones. No se emite nueva instrucción para W01 por esta entrega.

## 6. BLD03/BLD05, BLD04 y lotes pendientes

Conserva el target histórico y la fachada ZIP activos; no repitas reconstrucciones
históricas. Preserva las autorizaciones de Channel.zip limitadas a revisión y
perfil y las cuatro declaraciones SDK-style existentes. Reutiliza managed_build.py
y output_contract_v2.py de Worker-02. F02 sigue resuelto en alcance PE32.

Prioriza .NET SDK 8.0.428 Linux x64 y Microsoft.NETFramework.ReferenceAssemblies
net48 1.0.3 cuando se reciban sus originales binarios. No repitas búsquedas ni
adquisiciones fallidas bajo condiciones idénticas. No sustituyas binarios por
fuentes ni asumas que la instalación de npm resuelve .NET.

- SDK SHA-256: `6f8b64ef9644b11bcab6748ebfec088d2ae4868df26204bb2354c3ada0f09cbe`.
- net48 SHA-256: `8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2`.

Cuando estén admitidos, ejecuta los cuatro candidatos PE y compara Roslyn
directo con MSBuild; verifica propiedades evaluadas, CIL, PE, recursos y
reproducibilidad. No ejecutes originales ni dispositivos físicos. Conserva
los grupos Python independientes y locks históricos; Python 3.13 no dispone
aún de lock operativo. No introduzcas versiones arbitrarias ni repitas una
resolución offline sin nueva evidencia de disponibilidad.

## 7. BLD07: transición adjudicada

- Autoridad: XPR-COORD-0027-BLD07.
- Baseline de preservación: `2ee618bf774ba5f15d9a013ddba1b32bf974fa14`.
- SHA-256 independiente: `465ae206cea92c73415cac6c62517a3e8b482449188a96c55587f9559a589ede`.
- 12 actividades, 668 registros, 605 preservados, 63 nuevos.
- 139 entradas de política; 21 identidades activas evolucionadas.
- Build Engineering: 169 registros.
- 41 pruebas de gobernanza satisfactorias.

No apliques la transición AP de inc-0011. Coordinación creó la nueva política
contra coord-0026. Se reprodujo rechazo sin transición y con el digest previo.
Conserva los registros históricos y sus revisiones efectivas. Cualquier nueva
transición debe corresponder a los cambios reales y recibir adjudicación externa.

## 8. Continuidad operativa

Consulta AGENTS.md, .agents/context/common.md, las Skills aplicables y las
autoridades de doc/. Conserva evidencias y código versionable en Git. Utiliza
identidades Git explícitas y Tim Pope conforme a la autoridad vigente. Mantén
X01 deshabilitada, X02 abierta P0, X03 abierta, sin N4 integral, N5 o promoción
canónica. Continúa hacia inc-0012 si no existe y hay un avance efectivo; no
generes otro Assignment Contract ni un Delta exclusivamente administrativo.
Si sólo queda una autorización o insumo no disponible, comunica la frontera
precisa sin repetir restauraciones ni generar un incremento administrativo.
