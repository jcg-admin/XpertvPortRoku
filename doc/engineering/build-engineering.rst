Ingeniería inversa del proceso de construcción
==============================================

XPR-COORD-01 · coord-0014. El alcance comprende ART-001 a ART-004,
no sólo su código y comportamiento. Consultar :doc:`/engineering/provenance`,
:doc:`/engineering/assembly-detail`, :doc:`/engineering/managed-inventory`, :doc:`/engineering/build` y :doc:`/engineering/toolchain`.
Las afirmaciones de esta sección distinguen evidencia histórica,
construcción experimental y propuesta operativa.

Autoridades y fronteras
-----------------------

* Originales: XuperTV-Instalador.exe, XuperTV-Puente-PC.exe,
  XuperTV-v3-fixed.zip y XuperTV-vManguangua-fixed.zip. Se verificó
  igualdad byte a byte respecto de xpr-base-0001. No se ejecutan EXE
  originales ni se modifica su custodia.
* Reconstrucción histórica: recuperar el árbol, fuentes, referencias,
  recursos, atributos PE/CLR, versión y configuración compatibles con
  cada original. No se conoce el compilador exacto ni se recuperaron
  proyectos MSBuild originales. La coincidencia de contenido no prueba
  la procedencia exacta de un proceso de construcción.
* Reconstrucción experimental: build/profile.json, build/candidates.py,
  build/recover.sh, build/contracts.py y build/reconcile.py documentan el
  procedimiento histórico. No son la autoridad ejecutable vigente. Los resultados históricos N4 no se
  transfieren a otra revisión, toolchain o perfil.
* Perfil operativo: XPR-X02-PROFILES-0001 permite herramientas
  compatibles con identidad distinta, verificadas por consumidor.
  No sustituye los hashes históricos ni acredita reproducibilidad.

Cadena recuperada y dependencias
--------------------------------

.. list-table::
   :header-rows: 1

   * - Artefacto
     - Entradas y transformaciones verificadas en el código actual
     - Próxima evidencia
   * - ART-001, Installer.exe candidato
     - XuperTvInstaller.cs, Version.cs generado, referencias net48,
       Channel.zip como recurso lógico XuperTV-v3-fixed.zip.
       Roslyn directo, WinExe, AnyCPU.
     - Compilar, inspeccionar recurso y PE, comparar CIL y ejecutar
       arneses; formularios Windows pendientes.
   * - ART-002, Bridge.exe candidato
     - XuperTvBridge.cs, Version.cs generado, referencias net48,
       System.Web.Extensions; Roslyn directo. FFmpeg es dependencia
       de ejecución, no una entrada PE integrada por inferencia.
     - Compilar, inspeccionar PE/CIL, contratos de sesión, HLS y
       procesos; ejecución Windows pendiente.
   * - ART-003, alias experimental
     - manifest, components, images, rsc, source. Python zipfile,
       DEFLATE nivel 6, fechas normalizadas, validación bsc. Se excluye
       installer del ZIP. El alias experimental copia Channel.zip.
     - Comprobar CRC, rutas, bytes, diferencias contra original v3
       y validación del canal.
   * - ART-004, alias experimental
     - Mismo Channel.zip candidato. El original Manguangua tiene
       identidad propia y coincide con un recurso histórico de ART-001.
     - Comparar contra su propio original, no inferir igualdad
       histórica entre ambos ZIP por compartir alias experimental.

El build actual usa los perfiles optimized y diagnostic y opciones
explícitas de csc.dll (C# 5, determinismo, net48, WinExe, AnyCPU,
optimización diferenciada). No hay .csproj, .sln ni packages.lock.json
versionados en la revisión de entrada. La documentación de referencia
N4 en :doc:`/engineering/build` conserva dos construcciones independientes de
9b99313eb59e4a379f64b201be2e922e60f0bf67 por perfil. W03 reprodujo seis
identidades ZIP (tres nombres por perfil); faltan cuatro PE. Véanse
.agents/workspace/build-engineering/runs/provisioning-inc-0004/q02-pending.json y
research/runs/exec05/optimized.json y diagnostic.json. Esta revisión no
repite esas construcciones ni acredita N4 nuevo.

Arquitectura declarativa candidata
----------------------------------

Considerar MSBuild como coordinador del build, no sólo como soporte
para MSBuildWorkspace. Probar un proyecto SDK-style aislado para cada
programa, con lista explícita de fuentes y referencias, net48, C# 5,
WinExe, AnyCPU, propiedades deterministic y optimize por perfil,
atributos de versión controlados y el recurso ZIP con nombre lógico
exacto. Deshabilitar inclusión implícita de fuentes cuando interfiera
con el conjunto adjudicado. No introducir atributos duplicados ni
cambiar semántica por defaults del SDK.

El proyecto de empaquetado puede invocar el empaquetador Python existente
como tarea explícita, con entradas y salidas verificables; no requiere
convertir BrightScript a C#. Definir dependencia del instalador sobre
el ZIP exacto y conservar build independiente del puente. Mantener
separados PackageReference y packages.lock.json operativos, NuGet.Config
con fuentes autorizadas, global.json por perfil y manifiestos históricos.
No modificar los locks existentes para acomodar una hipótesis.

MSBuildLocator registra una instalación de MSBuild ya disponible.
MSBuildWorkspace obtiene compilaciones mediante design-time build; no
emite por sí solo los cuatro artefactos. Para análisis sin .csproj se
puede usar CSharpCompilation con las entradas explícitas de Roslyn.
Para compilar el proyecto declarativo no es obligatorio Locator:
puede utilizarse dotnet build o dotnet msbuild. Locator es pertinente
para un consumidor que hospeda MSBuild. Source Link vincula documentos
de depuración con una revisión de fuentes; Nerdbank.GitVersioning
vincula versionamiento con Git. Ambos son candidatos a trazabilidad,
no evidencia de su uso histórico. El perfil actual utiliza -debug- y
atributos de versión propios: introducir PDB o atributos nuevos cambia
las salidas y requiere un perfil separado. MicroBuild sólo se admite
si una necesidad concreta de targets/plugins lo justifica.

Condiciones de aceptación del candidato
----------------------------------------

1. Registrar cada entrada, versión, fuente, hash, licencia, TFM, ABI y
   dependencia transitiva; preservar el perfil histórico.
2. Comparar lista de fuentes, referencias, opciones efectivas, recursos
   y salida de compilador entre Roslyn directo y MSBuild. Comparar CIL,
   metadatos PE, entradas ZIP, CRC y recursos. Una diferencia debe tener
   disposición explícita; no se exige falsamente igualdad entre perfiles.
3. Ejecutar TDD discriminante y dos builds independientes de la misma
   revisión/perfil, con salidas y entornos aislados. Registrar manifest,
   hashes, SBOM, diagnósticos y diferencias. N4 sólo por artefacto y
   perfil realmente comparados. Separar N5 funcional y fronteras nativas.
4. No usar Design-Time Build o targets NuGet no inspeccionados como si
   fueran sólo lectura: pueden ejecutar tareas. No cargar paquetes
   externos antes de verificar procedencia, licencia y autorización.
5. No promover a producción, ejecutar originales, realizar OTA,
   instalación en Roku ni publicación remota en este encargo.

Tareas de continuidad
----------------------

.. list-table::
   :header-rows: 1

   * - ID / responsable vigente
     - Entregable y criterio observable
     - Estado
   * - BLD01 / W03 Q02, W01 R01--R05, W02 D01--D05
     - Matriz por ART, A/B/C, entradas, opciones, recursos y orígenes.
       Completar evidencia faltante de compilador y empaquetador;
       documentar qué no se puede inferir.
     - Parcial; base documentada aquí.
   * - BLD02 / W03 Q01
     - Resolver AP01--AP05; perfil operativo aislado y dependencias
       restaurables, incluyendo net48 y SDK compatibles.
     - Abierto; candidato no activado.
   * - BLD03 / W03 Q02 y W02 D01--D05
     - Candidato MSBuild SDK-style separado; contrastar opciones,
       CIL, PE y recurso contra Roslyn directo.
     - Propuesto; preparar y verificar precondiciones sin migración.
   * - BLD04 / W01 y W03 Q02
     - Contrato de empaquetado y dependencia del Installer sobre el
       ZIP exacto; comparar alias y originales separadamente.
     - Parcial; seis identidades ZIP históricas reproducidas.
   * - BLD05 / W03 Q02
     - Cuatro PE históricos pendientes (dos por perfil), y después
       dos construcciones independientes por perfil operativo.
     - Bloqueos por consumidor; no confundir con N4 anterior.
   * - BLD06 / W02 y W03 Q03
     - Cualificar análisis Roslyn, Locator/Workspace si corresponde,
       Source Link y versionamiento, más regresiones reales.
     - Abierto; no atribuir L6/N5 a análisis estático.
   * - BLD07 / Coordinación y W03 Q03
     - Resolver XPR-BLD-F01 mediante TDD y recuperación versionada;
       actualizar doc/ y workspace en cada entrega efectiva.
     - Abierto; bytes históricos recuperados, verificador global falla.

No se generan asignaciones nuevas: las tareas refinan R01--R05,
D01--D05 y Q01--Q03. La ausencia de SDK bloquea compilaciones, no la
preparación independiente de contratos, inventarios y empaquetado.

BLD01/BLD04 · Evidencia de Worker-01
------------------------------------

Inc-0009: dos reproducciones por original, usando 72/72 blobs
históricos y metadatos de cada ZIP original, DEFLATE nivel 6. ART-003
coincide con 69e04d3; ART-004 con 60dde2a, 8656d3b y 6bcb550. Los
cuatro empaquetados son idénticos a sus originales. No se identifica
el entorno histórico exacto ni se reconstruye desde fuentes solas.
Dos empaquetados experimentales por revisión local e integrada
coinciden dentro de la revisión; 76 entradas, CRC, XML, rutas y
recursos aprobados. Los alias experimentales siguen siendo copias
de Channel.zip; bsc/brs y PE pendientes. Ver :doc:`/engineering/reach` y
``research/worker01/inc-0009/package-results.json``.

BLD01/BLD03/BLD06 · Conciliación PE y recurso CLR
-------------------------------------------------

Recepción coord-0016: W02 inc-0008, inc-0009 e inc-0010. La matriz
PE/CLR y las cuatro declaraciones SDK-style se preservan como
candidatos aislados. Cuatro pruebas estáticas (30 mutaciones
rechazadas), cuatro pruebas independientes y cinco contratos CLR
reproducidos. No se ejecutó MSBuild ni Csc. Véase :doc:`/architecture/desktop-delta`.

ART-001 contiene ManifestResource 28000001, flags 1, Implementation 0,
nombre lógico XuperTV-v3-fixed.zip. El contenido, de 1480538 bytes,
coincide exactamente con ART-004, no ART-003. El offset histórico de
payload es 13284. El Channel.zip experimental de 6815806f contiene
1498949 bytes y tiene SHA-256
``42d0f79e4d4ad91bd4c6ed0b50539da3a4536f60b510e7d8c9760caad947649a``.
Los dos perfiles de Installer recibieron esos bytes; Bridge no
recibió el recurso. Esto acredita staging, no compilación.

XPR-BLD-RESOURCE-0001 fija la identidad por revisión y perfil, exige
verificar el recurso en el PE emitido y ausencia en Bridge. Los
offsets históricos no son invariantes de un candidato. Se requiere
control discriminante de flags y salida de Bridge, además de los
cinco contratos existentes. BLD03/05/06 parciales; X02 abierta.

Reconstrucción autónoma W01 (coord-0017)
----------------------------------------

ART-003 y ART-004 se reconstruyeron dos veces desde Git y perfiles
declarativos, sin consultar los ZIP originales durante la construcción.
Coordinación reprodujo cuatro salidas idénticas y el informe exacto;
12 contratos nuevos, siete anteriores y cuatro controles negativos.
Python 3.13.5, zlib 1.3.1, DEFLATE 6. Se admite la interfaz
XPR-W01-HIST-ZIP-0001 como candidata de integración. El constructor
valida su perfil de entrada, no la identidad histórica independiente:
una fecha DOS modificada genera un ZIP válido de SHA-256 diferente.
La admisión histórica exige fijar perfil y verificar tamaño y SHA-256
antes de promover. Channel.zip experimental sigue sujeto a
XPR-BLD-RESOURCE-0001. No se identifica el entorno histórico exacto
ni se acredita N4 integral, N5 o ejecución Roku.

Conciliación del candidato unificado W03 (coord-0018)
-----------------------------------------------------

Se recibieron inc-0006 a inc-0008, 74 altas. El candidato de 24 rutas
se verificó con preimágenes y postimágenes exactas, en un clon aislado
de la revisión vigente. Se reprodujeron 16 contratos de empaquetado y
19 de perfiles, 21 de 22 de workspace y dos ZIP históricos exactos.
El registro experimental de 11 productos no resuelve tres registros
evolucionados de Roku y Desktop. BLD07 permanece abierto. No se activa
el patch completo; se exige reconciliar el verificador de versiones,
reutilizar historical_builder.py de W01 inc-0010 y los cuatro proyectos
MSBuild de W02, manteniendo admisión y publicación separadas. Los
resultados de npm dry-run y uv rechazado no acreditan instalación.
X02 sigue P0; sin PE emitidos ni cualificación funcional nueva.

Conciliación del verificador de salida W02 (coord-0019)
-------------------------------------------------------

W02 inc-0011 recibido: 12 altas y una modificación documental,
13 postimágenes. Diez contratos CLR PE32 reproducidos y arnés
NativeListenerProbe regenerado byte a byte. Se admite output_contract.py
como candidato de verificación de salida, no como validador CLR general.
Se preservan los cuatro proyectos SDK-style y XPR-BLD-RESOURCE-0001.
XPR-BLD-CLR-F02: en una copia en memoria del Bridge histórico,
reducir a cero la longitud declarada del stream #~ no impide que
check_bridge acepte la ausencia de recursos. Se requiere verificar los
límites de metadatos antes de esa afirmación. No es un defecto funcional
acreditado en el ejecutable original. Los ensamblados candidatos no se
han compilado. 24/27 métodos preparados; quedan dos identidades
generadas de AcceptLoop y Main del Installer. Sin promociones L6.

Admisión histórica W01 (inc-0011)
---------------------------------

El candidato de admisión fija la política de coord-0017, perfil y
revisión antes de construir. Verifica longitud y SHA-256 de los bytes
emitidos en staging privado, independientemente de stdout. Publicación
local atómica sin reemplazo sólo tras aceptación; 13 contratos nuevos,
19 regresiones, dos admisiones reales y cuatro negativos. Se propone
``build/historical-zip.sh ART-003|ART-004 OUTPUT`` sin dependencia .NET.
No sustituye Channel.zip experimental ni activa el target compartido
hasta adjudicación. Véase :doc:`/engineering/reach` y
``research/worker01/inc-0011/integration-contract.json``.

Adjudicación de admisión histórica (coord-0020)
------------------------------------------------

Se verificaron 13 contratos de admisión, 19 regresiones, dos
admisiones reales y cuatro negativos. Se activa de forma provisional
``build/historical-zip.sh`` como target independiente: ART-003 y ART-004
reproducidos; Channel.zip rechazado como artefacto histórico. El
constructor de W01 inc-0010 y la admisión de inc-0011 constituyen la
implementación histórica única adjudicada. No se activa el candidato
unificado de W03. La publicación local no reemplaza archivos existentes;
se presupone un ambiente controlado y código/política verificados.
Channel.zip experimental 2.0.50, revisión 74992ee0e19e53abe13d359ea3be6316f422666b,
1498949 bytes, SHA-256 a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39:
se autoriza sólo como entrada para optimized y diagnostic de esa
revisión. No se acredita procedencia ni recurso de un nuevo PE.
R05: PID 257/263 e idioma spa conservados, ordinal invertido en
remultiplexado; no acredita selección de SceneGraph. BLD07 y X02 abiertas.

Recepción modular de W03 (coord-0021)
-------------------------------------

Se recibieron 59 altas de inc-0009 y se comprobaron las 28 postimágenes
propuestas en su referencia coord-0018. Se reprodujeron 68 contratos.
BLD07 se concilia de forma independiente: versiones de una ruta,
identidades de recuperación ancestrales y migración aditiva de Desktop.
BLD04: el target histórico activo de W01 conserva el único mecanismo
adjudicado de admisión. La fachada propuesta W03 debe delegar en él.
BLD03/05: la capa propuesta se basa en el lector CLR anterior; debe
reutilizar output_contract.py de W02 y resolver CLR-F02 antes de
admisión definitiva. AP01--AP05 conserva su candidato, pendiente de
conciliar invocaciones legacy y transición de política vigente.
No hubo nuevas instalaciones, compilaciones PE ni ejecución de runtimes.

R05 y continuidad del empaquetado (W01 inc-0012)
------------------------------------------------

Se preserva la adjudicación coord-0020 de ART-003/004 y del recurso
experimental por revisión/perfil. No se generan nuevas identidades ZIP
por mera recuperación. PSI de tres medios confirma PMT completas, CRC
válido, versión 0 e inventarios diferentes. Se preparan pruebas reales
de frontera de selección y parser; no se acredita ejecución BrightScript
ni SceneGraph. Véase :doc:`/engineering/reach` y
``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0012/audio-contracts.json``. X02 P0; BLD07 verificada localmente en coord-0021.

Recepción concurrente W01/W02 (coord-0022)
------------------------------------------

W01 inc-0012 y W02 inc-0012 conservan su genealogía independiente.
Se reproducen PMT y derivado de pista única, dos programas BRS preparados
(15 casos no ejecutados), y 22 contratos de metadatos PE32 también con
Python optimizado. F02 queda resuelto para el contraejemplo y el alcance
estructural verificados; output_contract_v2.py es el candidato posterior
al build, no una validación semántica general ni una prueba de procedencia.
Dos sucesores semánticos de cierres y Main mantenible completan 27/27
preparaciones; no acreditan ejecución ni equivalencia CIL individual.
No se generan otros constructores, verificadores generales ni arneses
equivalentes. X02 P0 condiciona ejecución real, no evidencia independiente.

Integración modular coord-0025
------------------------------

W03 inc-0010: 59 altas, seis checksums y 25 postimágenes propuestas
verificadas; 55 contratos reproducidos en su referencia coord-0021.
BLD04: se integra la fachada sin duplicar admisión histórica. Las 76
entradas del staging optimized coinciden con la propuesta y el ZIP de
1498949 bytes coincide con la autorización coord-0020. Véase
:doc:`/engineering/package-admission`. No se repitieron construcciones históricas.
BLD03/05: se integra la fachada conciliada con v2 de W02 inc-0012;
se rechazan cuatro longitudes anómalas de F02, 7 contratos de fachada,
22 regresiones v2 también bajo Python -O y cuatro staging. No hay PE
emitido; no se aplica la modificación histórica ni PE-transition.
Véase :doc:`/engineering/managed-build-admission`. AP01--AP05 conserva su condición
de candidata: toolchain.rst evolucionó, falta probar su ruta efectiva
de instalación y activación sobre los originales y resolver avisos
de licencia; ninguna transición AP de inc-0010 está autorizada.

Recepción AP01--AP05 (coord-0027)
---------------------------------

Se acepta el mecanismo condicionado de W03 inc-0011, con prueba real
npm y rechazo de propuestas de admisión pendientes. Se incorpora el
control de entorno Node previo a las sondas de versión y activación.
La restauración privada no equivale a admisión de licencias, procedencia
anfitriona ni activación compartida. BLD04 y la fachada PE32 v2 conservan
sus identidades; no se ejecutó MSBuild ni Roslyn. Véase :doc:`/engineering/operational-profiles`.

coord-0028: recepción y prueba privada .NET
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se recibieron los dos originales SDK 8.0.428 y net48 1.0.3 con
identidades históricas exactas y recuperación desde Library. Roslyn
emitió los cuatro candidatos experimentales de la revisión 74992ee0,
dos veces por perfil con identidades iguales; los ocho controles PE32
pasaron. Installer contiene el recurso autorizado y Bridge carece de
recursos administrados. MSBuild inicia y evalúa el proyecto, pero Restore
falla por el mutex NuGet-Migrations del entorno. No se ejecutó Windows,
no se acreditó equivalencia histórica ni se activó AP compartida.
Consultar ``research/runs/coord-0028/build-summary.json``.

Adjudicación de Coordinación 0030
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se integra inc-0013 de Desktop: evidencia de ocho PE Roslyn y 682
registros CIL conciliados con coord-0028. El consumidor Bridge
reproduce cinco controles y F04; se reproducen catorce controles
léxicos. El Installer reproduce dos controles y nueve fallas del
contrato de fixture. Se autoriza TDD localizado según la autoridad
XPR-COORD-0030-D04-0001, sin activar OTA ni X01.
El mutex falla cuando XDG_RUNTIME_DIR hereda /run/oai inexistente.
Un directorio privado existente permite la CLI normal, Restore y
Build: ocho construcciones MSBuild, cuatro pares idénticos y ocho
admisiones PE32 v2. Los 682 registros CIL coinciden con Roslyn;
las huellas de los PE completos difieren. No se modifica el SDK
ni se fabrican assets. No se acredita ejecución Windows nativa.
Consultar ``research/runs/coord-0030/disposition.json``.


Nota de cualificación XPR-TSK-ASIS-Q01-01
-----------------------------------------

La ruta acquire_x02 registra sólo verified_bytes_only; offline_provision/check_lot separa licencia y custodia; native_activation requiere adjudicación independiente. No se activó ninguna propuesta.

Referencia: ``XPR-TSK-ASIS-Q01-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q02-02
-----------------------------------------

La comparación histórica, rama privada y referencia activa registra diferencias de fuentes por SHA-256. Las rutas de construcción existentes permanecen; la futura distribución ZIP-only no es AS-IS.

Referencia: ``XPR-TSK-ASIS-Q02-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q01-03
------------------------------------------

En la revisión candidata inc-0019 se conservaron 127 ejecuciones satisfactorias reportadas. Ocho contratos representativos se reprodujeron con guard adicional de proceso, red y escritura fuera de temporales sintéticos; los ocho pasaron, sin consumo real de herramientas. La evidencia de este ensayo no modifica la referencia AS-IS ni acredita una protección integral frente a TOCTOU.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0002/XPR-TSK-ASIS-Q01-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q01-04
-----------------------------------------------

Se reprodujeron los seis contratos de staging aún pendientes bajo guard de procesos, red y escritura externa al fixture. Seis PASS, tres controles negativos del guard, cero eventos prohibidos observados y cero temporales residuales. Es evidencia experimental, no una cualificación nativa.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0003/XPR-TSK-ASIS-Q01-04/evidence.json``. Adjudicación pendiente.
