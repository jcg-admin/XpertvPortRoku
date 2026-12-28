.. _xpr-windows-verification:

Verificación local en Windows
=============================

Inicio rápido
-------------

#. Abre un worktree limpio en el OID completo autorizado y verifica los
   insumos descritos en «Entradas y captura».
#. Desde la raíz, en PowerShell local sin conexión externa, ejecuta los
   bloques de captura, resolución de referencias y arneses, en ese orden.
   Conserva las variables en la misma sesión.
#. Ejecuta el bloque separado de BrightScript y medios sintéticos sólo si
   forma parte del alcance autorizado. No es un prerrequisito de Bridge.
#. Conserva el recibo por revisión, entorno y alcance; registra como
   ``NOT_RUN`` lo no ejecutado.

La etapa identifica una ejecución, no el procedimiento ni un entorno
de despliegue. Registra la etapa indicada en el despacho junto con el OID
y el alcance; conserva los identificadores históricos (por ejemplo,
Stage 3). No repitas Stage 2 en ``44b92712``: sus 31 controles portables
ya se adjudicaron y no acreditan ejecución nativa.

El entorno de prueba usa datos sintéticos, bucle local y salidas temporales
fuera del repositorio. No es staging ni producción. Este procedimiento
no autoriza construir o iniciar Bridge, crear un ZIP, usar proveedor,
Roku físico, Installer u OTA, ni publicar. Los únicos ejecutables
producidos son arneses descartables.

Intérprete y política de la sesión
----------------------------------

Obtén la ruta del intérprete instalado desde el lanzador oficial
``py``, o usa la ruta absoluta conocida de una instalación confiable.
No uses el alias ``python.exe`` de ``WindowsApps``. Confirma el ejecutable
antes de iniciar la verificación, en la misma sesión PowerShell::

   $resolvedPython = & py -3 -c "import sys; print(sys.executable)"
   if ($LASTEXITCODE -ne 0 -or -not $resolvedPython) {
       throw 'No se pudo localizar Python instalado'
   }
   $pythonExe = $resolvedPython.Trim()

Si no tienes el lanzador, sustituye el bloque anterior por una asignación
como ``$pythonExe = 'C:\Tools\Python312\python.exe'`` con tu ruta real.
Para ambos métodos, verifica la ruta y versión a continuación::
   if (-not [IO.Path]::IsPathRooted($pythonExe) -or
       $pythonExe -match '[\\/]WindowsApps[\\/]' -or
       -not (Test-Path -LiteralPath $pythonExe -PathType Leaf)) {
       throw 'Se requiere un intérprete instalado fuera de WindowsApps'
   }
   & $pythonExe -c "import sys; assert sys.version_info >= (3, 11); print(sys.executable)"
   if ($LASTEXITCODE -ne 0) { throw 'Falló la verificación de Python' }

No cambies ``PATH`` ni la política de usuario o máquina. Si la política
aplicable permite scripts locales y el operador está autorizado, puede
usar ``Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned``
en esa sesión. Consulta primero ``Get-ExecutionPolicy -List``. Si una
política superior impide ejecutar el script, detente y registra el
bloqueo. No uses ``Bypass`` ni modifiques directivas de grupo.

Ejecutor offline para Bridge
----------------------------

Desde el worktree exacto y limpio, en PowerShell de Windows x64 y con la
red externa desconectada, usa archivos ya recuperados y una carpeta nueva
en NTFS fuera del repositorio::

   $head = 'OID completo autorizado'
   $out = 'D:\Pruebas XPR\bridge-verification'
   $sdkZip = 'D:\Insumos XPR\dotnet-sdk-8.0.428-win-x64.zip'
   $net48 = 'D:\Insumos XPR\net48.nupkg'
   & .\tests\desktop\run_windows_verification.ps1 `
       -ExpectedRevision $head -OutputDirectory $out `
       -SdkArchive $sdkZip -Net48Package $net48 -Python $pythonExe `
       -OfflineConfirmed

El ejecutor verifica ambos archivos antes de extraer y emite
``verification-receipt.json`` y registros por paso. Puedes limitar el
alcance con ``-Scope References`` o ``-Scope NativeHarnesses``.
``-OfflineConfirmed`` registra la confirmación del operador; no corta la
red por sí solo. No incluye Roku, FFmpeg ni empaquetado. Los bloques
manuales siguientes siguen disponibles para diagnóstico. La ejecución
en Windows de ``8f524480`` verifica 9 controles de listener y 31 de
sesión; no acredita el ejecutable productivo, STA/WinForms, FFmpeg real
ni Roku físico. No repitas esa campaña para completar otro alcance.

Para los arneses nativos del corte vigente, el ejecutor delega sólo la
captura del proceso hijo a Python. Exige código cero en el lanzador y
en el archivo de salida del propio arnés; preserva stdout y stderr sin
convertir bytes. MSBuild y la compilación siguen usando su captura
separada. Esto no cambia la revisión a la que pertenece cada recibo.

Reanudación por arnés
~~~~~~~~~~~~~~~~~~~~~

Para ejecutar sólo sesiones sin repetir Restore, ResolveReferences ni el
listener en una **revisión que ya contiene el ejecutor**, usa los mismos
archivos fijados y una carpeta de salida nueva::

   $out = 'D:\Pruebas XPR\bridge-session-retry'
   & .\tests\desktop\run_windows_verification.ps1 `
       -ExpectedRevision $head -OutputDirectory $out `
       -SdkArchive $sdkZip -Net48Package $net48 -Python $pythonExe `
       -OfflineConfirmed -Scope NativeHarnesses -Harness Session

Para repetir sólo el listener usa ``-Harness Listener`` y otro destino
nuevo. Sin ``-Harness``, el alcance nativo ejecuta ambos. El recibo nuevo
registra los arneses seleccionados; no importa resultados anteriores y
mantiene ``NOT_RUN`` en los pasos no seleccionados.

Continuación de la ejecución histórica Stage 3
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El complemento de ``d7566996`` ya acreditó los 9 y 19 controles.
No repitas esa ejecución para intentar cualificar el corte actual. El
bloque histórico sólo sirve para reproducir aquel corte con sus
insumos y una carpeta de evidencia independiente.

Si el worktree sigue en
``d75669961f3fecc70651d15ce5680bfbdeebde7f``, no uses el ejecutor moderno
ni copies fixtures desde otra revisión. Esa revisión tiene 9 controles
de listener y 19 de sesión, no 31 de sesión. Conserva la salida parcial
del listener como evidencia sin adjudicarla PASS si falta el código de
salida. No repitas Restore ni ResolveReferences: reutiliza el SDK, las
referencias verificadas y la carpeta de evidencias anterior sin
modificarlos. El listener puede reutilizar su ``Replay.exe`` anterior sólo si el
archivo existe, el recibo anterior contiene el mismo OID y el SHA-256
coincide con el registrado antes de la ejecución incompleta. Si falta
alguna de esas comprobaciones, recompila el arnés histórico. No
transfieras el resultado previo al recibo nuevo.

En la misma sesión PowerShell x64 con red externa desconectada, vuelve
al worktree histórico limpio. Usa ``$sdk`` y ``$refs`` ya verificados en
esa ejecución y ``$lab`` como directorio anterior de evidencia. Si se
cerró la sesión, asigna esas tres rutas explícitamente a sus ubicaciones
anteriores antes de continuar. Ejecuta este bloque con ``session``;
para obtener la salida completa del listener cambia sólo ``$harness``
a ``listener``, lo cual crea otra carpeta de evidencia::

   $expected = 'd75669961f3fecc70651d15ce5680bfbdeebde7f'
   $revision = git rev-parse HEAD
   if ($LASTEXITCODE -ne 0 -or $revision -cne $expected) {
       throw 'Revisión histórica incorrecta'
   }
   $dirty = git status --porcelain --untracked-files=all
   if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Worktree modificado' }
   $harness = 'session'
   $cases = @{ listener = 9; session = 19 }
   if (-not $cases.ContainsKey($harness)) { throw 'Arnés desconocido' }
   $dotnetExe = Join-Path $sdk 'dotnet.exe'
   if ((& $dotnetExe --version) -cne '8.0.428' -or $LASTEXITCODE -ne 0) {
       throw 'SDK histórico incorrecto'
   }
   foreach ($dll in 'mscorlib.dll','System.dll','System.Core.dll') {
       if (-not (Test-Path -LiteralPath (Join-Path $refs $dll) -PathType Leaf)) {
           throw 'Verifica las referencias net48 previamente fijadas'
       }
   }
   $previous = (Resolve-Path -LiteralPath $lab).ProviderPath
   $parent = Split-Path -Parent $previous
   $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($parent))
   if ($drive.DriveType -ne 'Fixed' -or $drive.DriveFormat -ne 'NTFS') {
       throw 'Se requiere un volumen NTFS local y fijo'
   }
   $run = Join-Path $parent ('stage3-d7566996-' + $harness + '-' + [guid]::NewGuid())
   New-Item -ItemType Directory -Path $run -ErrorAction Stop | Out-Null
   $revision | Set-Content -LiteralPath (Join-Path $run 'revision.txt')
   if ($harness -eq 'listener') {
       $test = 'tests/desktop/bridge_tcp_lifecycle'
       $fixture = Join-Path $test 'Loopback.cs'
       $generated = 'ListenerLifecycle.cs'
       $extra = @('--loopback')
   } else {
       $test = 'tests/desktop/d02_late_segment'
       $fixture = Join-Path $test 'Replay.cs'
       $generated = 'Declarations.cs'
       $extra = @()
   }
   $output = Join-Path $run 'fixture'
   $reuseListener = $null
   $previousRevision = $null
   $previousRevisionPath = Join-Path $previous 'revision.txt'
   if (Test-Path -LiteralPath $previousRevisionPath -PathType Leaf) {
       $previousRevision = [string](Get-Content -Raw -LiteralPath $previousRevisionPath)
       $previousRevision = $previousRevision.Trim()
   }
   if ($harness -eq 'listener' -and $previousRevision -ceq $expected) {
       $previousExe = Join-Path $previous 'listener/Replay.exe'
       $priorHashPath = Join-Path $previous 'listener.sha256'
       if ((Test-Path -LiteralPath $previousExe -PathType Leaf) -and
           (Test-Path -LiteralPath $priorHashPath -PathType Leaf)) {
           $recordedHash = (Get-Content -Raw -LiteralPath $priorHashPath).Trim()
           $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $previousExe).Hash
           if ($recordedHash -match '^[a-fA-F0-9]{64}$' -and $actualHash -ieq $recordedHash) {
               $reuseListener = $previousExe
           }
       }
   }
   $oldTemp = $env:TEMP
   $oldTmp = $env:TMP
   $oldPreference = $ErrorActionPreference
   try {
       $env:TEMP = $run
       $env:TMP = $run
       if ($reuseListener) {
           $exe = $reuseListener
           'REUSED_VERIFIED_EXECUTABLE' |
               Set-Content -LiteralPath (Join-Path $run 'compile.disposition')
           Get-FileHash -Algorithm SHA256 -LiteralPath $exe |
               ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'inputs.json')
       } else {
           $ErrorActionPreference = 'Continue'
           $global:LASTEXITCODE = $null
           & $pythonExe -B (Join-Path $test 'replay.py') $sdk $output @extra `
               --net48-references $refs 1> (Join-Path $run 'compile.stdout.log') `
               2> (Join-Path $run 'compile.stderr.log')
           $compileExit = $LASTEXITCODE
           if ($null -eq $compileExit) { $compileExit = 'EXIT_CODE_UNKNOWN' }
           $compileExit | Set-Content -LiteralPath (Join-Path $run 'compile.exit')
           $ErrorActionPreference = 'Stop'
           if ($compileExit -isnot [int] -or $compileExit -ne 0) {
               throw 'Compilación del arnés no acreditada'
           }
           $exe = Join-Path $output 'Replay.exe'
           Get-FileHash -Algorithm SHA256 -LiteralPath @(
               $fixture, (Join-Path $output $generated), $exe
           ) | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'inputs.json')
       }
       $stdout = Join-Path $run 'native.stdout.log'
       $stderr = Join-Path $run 'native.stderr.log'
       $ErrorActionPreference = 'Continue'
       $global:LASTEXITCODE = $null
       & $exe 1> $stdout 2> $stderr
       $exitCode = $LASTEXITCODE
       if ($null -eq $exitCode) { $exitCode = 'EXIT_CODE_UNKNOWN' }
       $exitCode | Set-Content -LiteralPath (Join-Path $run 'native.exit')
       $ErrorActionPreference = 'Stop'
       if ($exitCode -isnot [int] -or $exitCode -ne 0) {
           throw 'Ejecución nativa sin salida cero verificable'
       }
       $passed = @(Get-Content -LiteralPath $stdout | Where-Object { $_ -cmatch '^PASS ' })
       $unique = @($passed | Sort-Object -CaseSensitive -Unique)
       $failed = @(Get-Content -LiteralPath $stdout | Where-Object { $_ -cmatch '^FAIL(?:\s|$)' })
       $errors = Get-Content -Raw -LiteralPath $stderr
       if ($passed.Count -ne $cases[$harness] -or $unique.Count -ne $cases[$harness] -or
           $failed.Count -ne 0 -or -not [string]::IsNullOrEmpty($errors)) {
           throw 'Transcripción nativa no acreditada'
       }
       Write-Output $run
   } finally {
       $env:TEMP = $oldTemp
       $env:TMP = $oldTmp
       $ErrorActionPreference = $oldPreference
   }

Este bloque ejecuta el arnés de consola en primer plano. Si se
interrumpe, conserva sus archivos y no lo declares PASS sin código cero
y todas las etiquetas. Los hashes del bloque son observaciones de los
archivos del worktree y del arnés generado; no los atribuyas al formato
de recibo de una revisión posterior. Un nuevo resultado se adjudica
sólo al OID ejecutado.

Entradas y captura
------------------

Necesitas Windows con .NET Framework 4.8, un disco local NTFS, Git,
Python 3, SDK Windows 8.0.428 y referencias verificadas de
``Microsoft.NETFramework.ReferenceAssemblies.net48`` 1.0.3.
Si ya recibiste ambos archivos, puedes preparar una caché reutilizable
mediante :doc:`el procedimiento de aprovisionamiento </engineering/toolchain>`.
En Test, el ejecutor consume sólo archivos locales; no intenta
recuperarlos si faltan.
Verifica el SHA-512 del ZIP Windows x64 contra
``build/toolchain/downloads.sha512``, fijado a partir de los
`metadatos oficiales de Microsoft <https://builds.dotnet.microsoft.com/dotnet/release-metadata/8.0/releases.json>`__.
No generes un archivo auxiliar SHA-512 mediante escritura en modo texto.
La copia en Git usa LF y el verificador interpreta LF o CRLF sin cambiar
los bytes del archivo verificado. Desde Git Bash, con Python 3.11 o superior::

   python3 -B build/toolchain/verify_archive.py \
       build/toolchain/downloads.sha512 --artifact-root "/ruta/insumos Windows"

La verificación no descarga ni extrae archivos. Adquiere los insumos
por separado y verifica las huellas de FFmpeg y FFprobe contra la
custodia aprobada si se incluyen en la ejecución. No uses la huella
de la distribución Linux del SDK para Windows.
El SHA-256 del ``net48.nupkg`` fijado está en
``build/toolchain/downloads.sha256``. Extrae sus referencias en una
carpeta nueva; no las reemplaces por las de otro SDK instalado.
Para Roku verifica Node 22.16.0, brs 0.45.0 instalado desde su lock
y BSC 0.73.9; una instalación de Node 24 no cubre ese perfil.

Usa PowerShell de 64 bits en Windows de 64 bits para leer la vista nativa
del Registro. La puerta exige el valor mínimo de Release publicado por
`Microsoft para .NET Framework 4.8 <https://learn.microsoft.com/es-mx/dotnet/framework/install/how-to-determine-which-versions-are-installed>`_: 528040. Una versión posterior supera el mínimo, pero no se reporta como 4.8 exacta.

En una sesión PowerShell local, desde la raíz y con conexión externa
deshabilitada tras provisionar herramientas, fija las rutas y el OID
completo de la revisión autorizada. Los parámetros de esta sesión no cambian la
configuración global de Git. Conserva el estado de salida de cada comando.

.. code-block:: powershell

   $ErrorActionPreference = 'Stop'
   $expected = 'OID_COMPLETO_AUTORIZADO'
   $sdk = (Resolve-Path 'C:\XPR-tools\dotnet-8.0.428').Path
   $refRoot = (Resolve-Path 'C:\XPR-tools\net48-1.0.3\build').Path
   $refs = Join-Path $refRoot '.NETFramework\v4.8'
   $dotnet = Join-Path $sdk 'dotnet.exe'
   $msbuild = Join-Path $sdk 'sdk\8.0.428\MSBuild.dll'
   $root = (git rev-parse --show-toplevel).Trim()
   $head = (git rev-parse HEAD).Trim()
   if ($head -ne $expected -or (git status --porcelain)) {
       throw 'Revisión inesperada o árbol modificado'
   }
   $lab = Join-Path $env:TEMP ('xpr-windows-verification-' + [guid]::NewGuid())
   New-Item -ItemType Directory $lab | Out-Null
   $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($lab))
   if ($drive.DriveFormat -ne 'NTFS' -or $drive.DriveType -ne 'Fixed') {
       throw 'Se requiere un volumen NTFS fijo y local'
   }
   $head | Set-Content (Join-Path $lab 'revision.txt')
   Get-CimInstance Win32_OperatingSystem |
       Select-Object Caption,Version,OSArchitecture |
       ConvertTo-Json | Set-Content (Join-Path $lab 'windows.json')
   $drive.DriveFormat | Set-Content (Join-Path $lab 'volume-format.txt')
   $frameworkPath = 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full'
   $framework = Get-ItemProperty -LiteralPath $frameworkPath -ErrorAction SilentlyContinue
   $release = $framework.Release
   if ($null -eq $release) { $release = 'NOT_FOUND' }
   $release | Set-Content (Join-Path $lab 'net48-release.txt')
   if ($release -isnot [int] -or $release -lt 528040) {
       throw 'Se requiere .NET Framework 4.8 o posterior; no se ejecutan los arneses'
   }
   if ((& $dotnet --version) -ne '8.0.428') { throw 'SDK incorrecto' }

Restore y ResolveReferences, sin compilación
---------------------------------------------

.. code-block:: powershell

   foreach ($d in 'home','feed','packages','obj','products') {
       New-Item -ItemType Directory (Join-Path $lab $d) | Out-Null
   }
   $cfg = Join-Path $lab 'NuGet.Config'
   '<configuration><packageSources><clear/></packageSources></configuration>' |
       Set-Content -Encoding Ascii $cfg
   $env:DOTNET_ROOT = $sdk
   $env:DOTNET_CLI_HOME = Join-Path $lab 'home'
   $env:NUGET_PACKAGES = Join-Path $lab 'packages'
   $env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
   $env:DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE = 'true'
   $env:MSBuildEnableWorkloadResolver = 'false'
   $project = Join-Path $root 'xupertv-desktop\bridge\XuperTvBridge.csproj'
   $baseArgs = @($msbuild, $project, '-nologo',
       "-p:FrameworkPathOverride=$refs", "-p:TargetFrameworkRootPath=$refRoot/",
       "-p:RestoreConfigFile=$cfg", "-p:RestoreSources=$lab/feed",
       '-p:RestoreFallbackFolders=', '-p:NuGetAudit=false',
       "-p:BaseIntermediateOutputPath=$lab/obj/", "-p:OutputPath=$lab/products/",
       '-p:ImportDirectoryBuildProps=false', '-p:ImportDirectoryBuildTargets=false')
   & $dotnet @baseArgs '-t:Restore' > (Join-Path $lab 'restore.log')
   $LASTEXITCODE | Set-Content (Join-Path $lab 'restore.exit')
   if ($LASTEXITCODE -ne 0) { throw 'Restore falló' }
   & $dotnet @baseArgs '-t:ResolveReferences' '-getItem:ReferencePath' > `
       (Join-Path $lab 'references.json')
   $LASTEXITCODE | Set-Content (Join-Path $lab 'references.exit')
   if ($LASTEXITCODE -ne 0) { throw 'ResolveReferences falló' }
   $resolved = (Get-Content -Raw (Join-Path $lab 'references.json') |
       ConvertFrom-Json).Items.ReferencePath
   $prefix = [IO.Path]::GetFullPath($refs).TrimEnd('\') + '\'
   if (@($resolved).Count -ne 12 -or
       @($resolved.FullPath | Sort-Object -Unique).Count -ne 12) {
       throw 'Se esperaban 12 referencias distintas'
   }
   foreach ($item in $resolved) {
       if (-not $item.FullPath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
           throw 'Referencia ajena al conjunto fijado'
       }
       Get-FileHash -Algorithm SHA256 -LiteralPath $item.FullPath |
           Select-Object @{Name='Name';Expression={Split-Path $_.Path -Leaf}},Hash |
           ConvertTo-Json -Compress | Add-Content (Join-Path $lab 'reference-hashes.jsonl')
   }
   $assemblies = @(Get-ChildItem (Join-Path $lab 'obj') -Recurse -File |
       Where-Object { $_.Extension -in '.exe','.dll' })
   if (@(Get-ChildItem (Join-Path $lab 'products')).Count -ne 0 -or
       $assemblies.Count -ne 0) {
       throw 'Salida no permitida'
   }

Se esperan ambos códigos en cero y 12 referencias en las entradas net48
verificadas. No se admite ``Build``, ``CoreCompile`` ni cambiar la guarda
de construcción si falla el comando. Si aparece un bloqueo, registra el
mensaje sin sustituir referencias ni activar repositorios remotos.

Escenarios net48 con archivos NTFS y loopback
--------------------------------------------

En el corte vigente, usa el ejecutor offline descrito arriba para correr
los arneses compilados contra net48, no ``XuperTV-Bridge.exe``. Éste exige
9 controles TCP del listener y 31 controles de sesión. Si sólo falta
una suite, usa ``-Scope NativeHarnesses`` y el selector ``-Harness``.

Conserva el recibo, las huellas de los archivos C#, stdout, stderr y el
código de salida. Una etiqueta PASS repetida no sustituye un caso
faltante. ``COMPILED_NOT_RUN`` sólo acredita compilación; ``TIMEOUT``,
``EXIT_CODE_UNKNOWN`` y ``CAPTURE_INCOMPLETE`` no acreditan ejecución PASS.
Los arneses no demuestran operación WinForms o FFmpeg en una sesión
real, ni cierre del criterio ACL D05. Para ``d7566996``, usa la
continuación histórica separada, con sus conteos propios.

BrightScript, FFmpeg, entrega HLS y huellas
------------------------------------------

Para nuevos cortes, usa el ejecutor de
``build/roku/windows/media_executor.py``. Selecciona Node y npm privados,
restaura brs y BrighterScript con la caché offline descrita en
:doc:`../engineering/toolchain`, y usa el manifiesto multimedia cuyo
SHA-256 haya sido adjudicado por Dirección. Consulta las variables y
la invocación completa en ``build/roku/windows/README.md``. No se usa
``node`` de PATH ni ``npm.ps1``, ni se modifican políticas del equipo.

El comando deja los bytes de stdout y stderr, los códigos de salida y
un recibo estructurado en un directorio nuevo fuera del checkout. La
declaración offline no administra el firewall: mantén sólo loopback
disponible para la prueba. El resultado es compilación de fuentes más
controles de formatos y fallas sintéticas; no observa la publicación de
segmentos de Bridge en NTFS, WinForms ni un nodo Video físico.

Para caracterizar las huellas de Bridge por separado:

.. code-block:: powershell

   & $pythonExe -B build/source_identity.py $root $head xupertv-desktop/bridge/XuperTvBridge.cs > `
       (Join-Path $lab 'bridge-source-identity.json')
   if ($LASTEXITCODE -ne 0) { throw 'No se pudieron leer ambas huellas' }
   git ls-files --eol -- xupertv-desktop/bridge/XuperTvBridge.cs |
       Set-Content (Join-Path $lab 'bridge-eol.txt')
   git status --porcelain | Set-Content (Join-Path $lab 'final-status.txt')

Se esperan cuatro casos de medio: MP4, TS progresivo, HLS/TS y HLS/fMP4,
con H.264/AAC, entrega HTTP de segmentos, control de recurso faltante y
``physical=NOT_RUN``. El BSC sólo compila fuentes. La identidad registra
separadamente SHA-256 canónico del blob Git y SHA-256 de bytes del
checkout; una diferencia es observable, no se atribuye a CRLF sin
cotejo de la conversión y del estado Git.

Antes de entregar, revisa que los logs no expongan usuarios, rutas
privadas, direcciones o credenciales. Conserva la revisión, huellas,
conteos, salidas y códigos; no adjuntes ``Replay.exe``, DLL o medios.
Guarda evidencia autorizada de la etapa en ``Library/Roku/evidence/``
en su propia carpeta por revisión. No reemplaza los dos originales
de Stage 1 y Stage 2.

Diagnóstico de replays BrightScript sin aserciones
--------------------------------------------------

Cuando sólo fallan las suites alojadas por ``player_host.brs``,
conserva los ``.log`` y ``.exit`` de playback_transitions,
session_ownership, session_delivery y audio_ownership. Conserva también
``bridge_transport.log``, stdout y stderr globales, la revisión,
las versiones y las huellas de los guiones. Un código global 1 no
identifica por sí solo el contrato funcional que se habría probado.

Con el Node privado y la raíz del paquete brs ya restaurada (la carpeta
``node_modules/brs``, no su shim ni ``bin/cli.js``), ejecuta el
diagnóstico separado. No cambia la dependencia:

.. code-block:: powershell

   & $Node tests/roku/probe_scenegraph_glob.mjs $BrsPackageRoot

Antes del replay, ejecuta la sonda independiente con el mismo Node y el
CLI JavaScript de brs que usaría la prueba:

.. code-block:: powershell

   $BrsCli = Join-Path $BrsPackageRoot 'bin/cli.js'
   & $Node tests/roku/check_scenegraph_prerequisite.mjs $BrsCli
   if ($LASTEXITCODE -ne 0) { throw 'SceneGraph no descubierto; conserva la salida de la sonda' }

La sonda crea una aplicación temporal con un componente XML propio.
Exige una marca exacta de descubrimiento además del código cero.
``replay_sessions.sh`` aplica esa precondición y conserva
``<results>.scenegraph.log`` sin sobrescribir una bitácora previa.
Si falla, no inicia las suites; la ausencia de casos no es una falla de
funcionamiento de Roku. No se modifica el paquete brs ni los locks.

El probe compara patrones; no invoca SceneGraph nativo ni reproduce
automáticamente las cuatro suites. Si el arnés heredado aborta antes
de toda aserción con ``pipefail``, revisa los finales de línea de
los guiones en una copia de diagnóstico, sin cambiar los originales.

Modo de compatibilidad explícito
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El adaptador versionado trabaja con una copia desechable de las
dependencias privadas. Verifica la huella conocida del procesador de
brs 0.45.0 antes de modificar sólo esa copia. Busca los XML mediante
un patrón relativo con ``cwd`` literal y usa separadores de glob en
las rutas de scripts. Esto evita tratar caracteres del directorio como
sintaxis del patrón. La dependencia original y ambos locks no cambian.

En PowerShell, para un diagnóstico mínimo del mismo modo que usará el
replay:

.. code-block:: powershell

   $BrsCli = Join-Path $BrsPackageRoot 'bin/cli.js'
   $Adapter = (Resolve-Path 'tests/roku/run_scenegraph_brs.mjs').Path
   & $Node tests/roku/check_scenegraph_prerequisite.mjs $BrsCli --adapter $Adapter
   if ($LASTEXITCODE -ne 0) { throw 'Descubrimiento SceneGraph no verificado' }

Desde Git Bash, selecciona el ``node.exe`` absoluto privado. La
raíz ``tools`` contiene los lotes restaurados ``brs/`` y ``bsc/``.
Este modo usa sus entradas JavaScript, no necesita lanzadores de npm
ni reemplazar el Node de PATH. Selecciona una salida nueva:

.. code-block:: bash

   export XPR_NODE_EXE="$private_node_exe"
   export tools="$private_toolchain_root"
   export results="$new_replay_results"
   XPR_SCENEGRAPH_ADAPTER=on coverage=off bash tests/roku/replay_sessions.sh

En ese modo el replay usa el mismo adaptador para la precondición y los
casos, y verifica los códigos de salida y los conteos originales. No es
modo de cobertura. Los tres guiones Bash tienen conversión de checkout
LF limitada por ruta; no requiere cambios en Git global. El pase local
con el adaptador no sustituye la reejecución nativa en Windows. La
excepción histórica es el complemento de 180 casos en ``7b58ca63``
con la normalización experimental, no con este adaptador versionado.
Consulta :doc:`../project-management/planning/execution-populations`.

Selección y diagnóstico de los arneses Bridge
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Cada objetivo Windows se verifica por revisión exacta y herramientas
privadas. Si los insumos y referencias del corte ya se adjudicaron,
selecciona ``-Scope NativeHarnesses`` con ``-Harness Listener`` o
``-Harness Session`` según la evidencia que falta; no repitas
``References`` por rutina. El ejecutor rechaza un alcance vacío.
Ante un fallo, revisa ``failure_phase`` y la salida de la etapa:
compilación, ejecución y validación de la transcripción no tienen el
mismo significado. Un arnés net48 no acredita WinForms, procesos
FFmpeg ni entrega de un distribuible.

Vigencia de las evidencias: Dirección adjudicó el replay de
``92eb592d`` en Windows con adaptador versionado y Node privado.
Consulta :doc:`../project-management/planning/execution-populations`.
Para una revisión posterior conserva nuevas huellas y recibos, y
repite sólo las verificaciones aplicables que hayan cambiado. La
validación BSC en ese expediente es del canal fuente, no de un ZIP.


Verificación de la ventana y del puerto de Bridge
-------------------------------------------------

Esta comprobación requiere autorizar por separado la ejecución de la
revisión Windows que contiene el control. No ejecutes esta prueba con
el EXE privado anterior: no incluye el cambio de interfaz.

1. Confirma que la ventana muestra la versión del ensamblado y que el
   crédito histórico permanece en ``NOTICE.txt``, no en el encabezado.
2. Con FFmpeg verificado, abre el puerto local 8787. Comprueba que el
   estado indica que Bridge lo abrió y que su ``/ping`` responde desde
   el mismo Windows. Este estado local no acredita acceso desde Roku.
3. Selecciona **Cerrar puerto local**. Comprueba que desaparece el
   listener de Bridge y se detiene su transmisión. No se cambia ninguna
   regla del firewall. **Cortar video actual** no cierra el puerto.
4. En una máquina de prueba, con un listener sintético ajeno ya abierto
   en 8787, comprueba que Bridge no se declara dueño y no cierra ese
   listener. Tras liberar el puerto, vuelve a abrirlo desde Bridge.
5. Sin FFmpeg al iniciar, comprueba que el intento de apertura no inicia
   el listener. Si no se puede consultar el inventario local, el estado
   debe permanecer no disponible y no confundirse con cerrado.

No cambies políticas de firewall ni abras puertos al exterior durante
esta prueba. La verificación portable emplea dobles y un puerto efímero
en loopback; no sustituye esta comprobación en WinForms.
