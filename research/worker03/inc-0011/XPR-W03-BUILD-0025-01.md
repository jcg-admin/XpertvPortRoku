# XPR-W03-BUILD-0025-01 — Activación cualificada y construcción administrada

**Versión:** 1.0.0  
**Emisor:** XPR-COORD-01  
**Destinatario único:** XPR-WORKER-03 — Build and Quality Engineering  
**Assignment:** XPR-W03-A0001, Q01–Q03 (sin sustitución).

## 1. Recepción y continuidad

Se acepta worker-03-inc-0010 como incremento de evidencia, preservando
su commit original 0730d303553a9ea496f40621bc7cd6ac56018317, árbol
37fe7185f4716e1de74a6c039541b8501737e388, padre e10c7ceab23c132b079ddd6507c147031d2d9b21
y SHA-256 de expediente
`9f0de52e9b5fdc1d46fbb182760850fc0f39c95a298ae83932aa573fe5381675`.
Se verificaron 59 postimágenes, seis checksums, 25 postimágenes propuestas
y 55 contratos sobre la referencia original; se conservó la adaptación
de permisos de fixture para 19 regresiones. No repitas esas entregas.
Conserva cualquier incremento posterior efectivo y no sustituyas su padre
local por el commit integrado.

Recupera **xpr-integrated-0023 / coord-0025** desde:

- Library/Roku/xpr-coord-0025-delta.tar.xz
- SHA-256: `669b94ff5e13c783b6e3468b799b398c2867f8737447e997eb26e314bf723f5d`
- HEAD: `0223bb885b12078b1bc9ca9277374be141f4a7d0`
- Tree: `b0e4f365238ed5b6fc1644dbd58531896c4c7fa6`
- 1326 archivos, 40 miembros, 39 checksums, 38 entradas de manifiesto.

Consulta active-revision.json y disposition.json. Esta instrucción
complementa la de aprovisionamiento BUILD-0024-01; no invalida avances
posteriores ya efectivamente publicados.

## 2. Disposición de las tres unidades

| Unidad | Disposición | Siguiente condición |
|---|---|---|
| BLD04 | Fachada integrada provisionalmente | Uso efectivo y regresión por cambios |
| BLD03/BLD05 | Fachada conciliada de staging y control PE32 integrada | SDK/net48 y builds efectivos |
| AP01–AP05 | Candidata no activada | Conciliar doc, licencias, host, instalación y activación |

Se conservan sin modificación las fuentes productivas, los lockfiles,
el target histórico de W01 y las fuentes del verificador de W02.
No se aplicaron AP-transition.patch, PE-transition.patch ni combined-policy.json.
No se generaron nuevos PE ni se acreditó ejecución nativa.

## 3. AP01–AP05 — prioridad P0

No repitas adquisiciones de los 248 paquetes npm. Coord-0024 acredita
custodia e instalación privada de brs/bsc con Node 22.16.0/npm 10.9.2,
no activación compartida. Recupera y verifica, si todavía no dispones de
los bytes exactos, desde Library/Roku:

- xpr-npm-all-originals.tar.gz: `950e8ab214f0ad5860ba1ddb25de85dae110fb0ce4395d1e8041b52f16a143c8`
- xpr-npm-recovered-34.tar.xz: `c5a91ee265de39a2a225d41fd86fe052c7d374d252fe3992bfece1e305ad3a2d`
- npm-complete-receipt.json: `3226f4274c41777632dd83db80500984eaa54189c9384d82811865add3192b0f`

Reutiliza la restauración privada ya probada (coord-0024), incluyendo
seed-verified-cache.cjs cuando corresponda. La nueva ruta del candidato
AP debe demostrar instalación real con los originales y locks intactos,
no solamente dry-run o fixtures. Coordinación reprodujo 8 contratos
nuevos y 19 regresiones sobre coord-0021; verificó además npm cache add
sobre brs-0.45.0.tgz en caché privada, exit 0, no la ruta completa AP.

Concilia la preimagen de doc/channel/toolchain.rst con los hechos de
coord-0023 y coord-0024. Preserva los mecanismos legacy adjudicados:
research/bootstrap.sh, build/recover.sh, build/env.sh, build/node-tools.sh.
Comprueba preparación Git sin runtimes y build con adjudicación expresa;
no bloquees consumidores independientes (ZIP, brs y bsc) por .NET/Python.

El inventario npm-license-inventory.json contiene 248 declaraciones de
licencia e identidades de bytes comprobadas. Ocho paquetes no presentan
un archivo cuyo nombre coincida con la búsqueda de avisos/licencias:
buffer-alloc 1.2.0, buffer-alloc-unsafe 1.1.0, buffer-fill 1.0.0,
errno 0.1.8, memory-fs 0.4.1, truncate-utf8-bytes 1.0.2,
require-relative 0.8.7 e isarray 1.0.0.
No equivale a que carezcan de licencia. Verifica sus textos, avisos,
fuentes correspondientes y referencias exactas cuando estén disponibles;
no inventes textos ni atribuyas una aprobación jurídica a metadatos.
Prepara por lote la evidencia de licencia/custodia, snapshot anfitrión,
ABI, perfil, ejecutables, locks, árbol instalado y consumidores. Presenta
el documento candidato de adjudicación; no autoautorices su digest ni
el de la activación. Conserva comprobaciones negativas y no alteres los
originales. No es necesario repetir las 248 comprobaciones ya acreditadas
si su identidad permanece intacta; utiliza el inventario adjudicado y
resuelve las brechas concretas.

Mantén XPR-X02-PROFILES-0001 y W03-C5-04 abierta mientras no se satisfagan
sus criterios efectivos. La ausencia de una aprobación definitiva de
activación no impide ejecutar las restauraciones privadas ya autorizadas
por Coordinación ni las operaciones independientes. Facilita a W01 la
restauración y los consumidores existentes; no modifiques sus arneses.

## 4. BLD04 — fachada adjudicada

Conserva build/declarative/package_channel.py, Package.proj (fachada
MSBuild opcional) y test_package_facade.py. No dupliques el constructor
ni historical_admission.py: delega exclusivamente en build/historical-zip.sh.
No repitas las reconstrucciones históricas. Se reprodujeron 11 contratos
y se verificó desde Git la igualdad exacta de las 76 entradas del
Channel.zip experimental para revisión 74992ee0e19e53abe13d359ea3be6316f422666b.

Autoridad de entradas autorizada sólo para optimized de dicha revisión:
research/runs/coord-0025/channel-input-authorization-optimized.json,
SHA-256 `70dcb1cc434808303f231d342efd3335291716bcd54dae1746085708687708e9`.
Salida: 1498949 bytes, SHA-256
`a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39`.
Se conservan las autorizaciones CLR optimized y diagnostic de coord-0020
como entradas del Installer de esa revisión; no son una autorización
universal de otros perfiles de empaquetado ni otros commits.
No empaquetes de nuevo sólo por recibir coord-0025. La verificación bsc
previa no acredita ejecución nativa ni evaluación de Package.proj.

## 5. BLD03/BLD05 — ejecución real P0

Utiliza build/declarative/managed_build.py y sus contratos conciliados.
Se admitieron siete contratos de fachada, cuatro staging (dos Bridge,
dos Installer) y las 22 regresiones v2 también bajo Python -O.
Se mantuvieron los cuatro estímulos F02; se ajustó sólo el patrón de
mensaje del test a los diagnósticos #~ de v2. La propuesta de cambiar
research/worker02/inc-0011/output_contract.py queda sin aplicar.
No se requiere PE-transition.patch; no reabras F02 dentro de su alcance
PE32. Utiliza exclusivamente output_contract_v2.py y metadata_bounds.py
de W02 inc-0012, sin otro parser ni otro conjunto de proyectos.

Sigue pendiente adquirir/admitir las distribuciones binarias:

- dotnet-sdk-8.0.428-linux-x64.tar.gz, SHA-256
  `6f8b64ef9644b11bcab6748ebfec088d2ae4868df26204bb2354c3ada0f09cbe`
- microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg, SHA-256
  `8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2`

Consulta el inventario X02. Si ya se dispone de originales o un perfil
compatible admitido, verifica y ejecuta Roslyn directo y MSBuild en
staging privado, offline. No confundas archivos fuente con SDK binario.
Registra compilador, propiedades Csc efectivas, referencias y recursos,
PE/CIL, atributos, identidades y reproducibilidad por perfil. Bridge
independiente del ZIP; Installer con Channel.zip explícitamente autorizado.
Comprueba los ensamblados realmente emitidos con v2; no presupongas
procedencia ni comportamiento funcional por sólo cumplir PE32. Dos
builds independientes por perfil cuando proceda; no exijas igualdad
histórica a un compilador distinto. Windows/STA sólo para arneses nativos.
No bloquees los demás lotes Python, ILSpy y PlantUML entre sí.

## 6. BLD07 — transición explícita vigente

XPR-COORD-0025-BLD07:

- Baseline de preservación: `213b230ac5b2ddea6bdc5532ee2cec5a4bbc3a03`.
- Política: research/workspace-evolution.json.
- SHA-256 autorizado independientemente:
  `893e9900eb6a31222943a561b818c41a4432a13be7bf84b2f46ee38e9bdbfc6a`.
- 12 actividades, 416 registros, 383 anteriores preservados, 33 nuevos.
- 129 entradas de política; 13 identidades activas evolucionadas.
- 41 pruebas de Workspace, Git y publicación satisfactorias.

Se rechazó la autorización anterior; no apliques las transiciones de
inc-0010 sobre esta política. Si se acepta AP, prepara únicamente la
transición de identidades activas necesaria (incluido node-tools.sh) sobre
la revisión vigente. Conserva registros íntegros y revisiones históricas
efectivas; exige aprobación independiente antes de activar. No copies
manifiestos experimentales. Registra nuevos productos contra sus commits
integrados efectivos, diferenciando W03 y Coordinación. Documenta en
reStructuredText, doc/ y .agents/ conforme a AGENTS.md y Skills vigentes.

## 7. Entrega y frontera efectiva

Conserva XPR-W03-A0001, Q01–Q03, ocho lotes, 287 distribuciones históricas,
los seis resultados históricos previamente reproducidos, 248 originales
npm Linux verificados y cuatro construcciones PE pendientes. Continúa
worker-03-inc-0011 sólo si aún no existe y hay avance técnico efectivo;
si ya existe, preserva su genealogía y continúa desde el padre real.
Presenta AP como unidad independiente, con pruebas y pre/postimágenes
sobre la revisión vigente; no repitas BLD04 ni PE/CLR ya conciliados.
No generes otro Assignment Contract ni Delta administrativo. Mantén
X01 deshabilitada, X02 P0 para lo pendiente y X03 abierta. Sin ejecución
de originales, OTA, dispositivos físicos, publicación remota, N4 integral,
N5 o promoción canónica. Comienza por las actividades independientes
realmente disponibles y comunica la frontera precisa si alguna no procede.
