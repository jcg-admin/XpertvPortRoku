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

Ejecutor offline para Bridge
----------------------------

Desde el worktree exacto y limpio, en PowerShell de Windows x64 y con la
red externa desconectada, usa archivos ya recuperados y una carpeta nueva
en NTFS fuera del repositorio::

   $head = 'OID completo autorizado'
   $out = 'D:\Pruebas XPR\bridge-verification'
   $sdkZip = 'D:\Insumos XPR\dotnet-sdk-8.0.428-win-x64.zip'
   $net48 = 'D:\Insumos XPR\net48.nupkg'
   $pythonExe = (Get-Command python.exe).Source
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
completa de este ejecutor en Windows sigue pendiente de cualificación.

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

Si el worktree sigue en
``d75669961f3fecc70651d15ce5680bfbdeebde7f``, no uses el ejecutor moderno
ni copies fixtures desde otra revisión. Esa revisión tiene 9 controles
de listener y 19 de sesión, no 31 de sesión. Conserva la salida parcial
del listener como evidencia sin adjudicarla PASS si falta el código de
salida. No repitas Restore ni ResolveReferences: reutiliza el SDK, las
referencias verificadas y la carpeta de evidencias anterior sin
modificarlos. El listener puede reutilizar su ``Replay.exe`` anterior sólo si el
archivo existe y su SHA-256 coincide con el registrado antes de la
ejecución incompleta; si no puede comprobarse, recompila el arnés. No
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
   $pythonExe = (Get-Command python.exe).Source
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
   if ($harness -eq 'listener') {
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
       if ($passed.Count -ne $cases[$harness] -or $unique.Count -ne $cases[$harness] -or
           $failed.Count -ne 0 -or (Get-Item -LiteralPath $stderr).Length -ne 0) {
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

Los siguientes comandos ejecutan únicamente los arneses compilados
contra net48, no ``XuperTV-Bridge.exe``. El primero prueba nueve
controles TCP con la lógica productiva del listener. El segundo prueba
31 controles de propietario, STOP, SID reutilizado, limpieza y archivos
temporales con fuentes productivas, procesos simulados y flujos en
memoria. A diferencia de Stage 2, se ejecutan bajo net48; no acreditan
WinForms, procesos FFmpeg de una sesión real ni el criterio ACL D05.

.. code-block:: powershell

   $oldTemp = $env:TEMP
   $oldTmp = $env:TMP
   try {
       $env:TEMP = $lab
       $env:TMP = $lab
       foreach ($name in 'listener','session') {
           $out = Join-Path $lab $name
           if ($name -eq 'listener') {
               $runner = 'tests/desktop/bridge_tcp_lifecycle/replay.py'
               $options = @('--loopback')
               $count = 9
           } else {
               $runner = 'tests/desktop/d02_late_segment/replay.py'
               $options = @()
               $count = 31
           }
           python -B $runner $sdk $out @options --net48-references $refs *> `
               (Join-Path $lab "$name-compile.log")
           $LASTEXITCODE | Set-Content (Join-Path $lab "$name-compile.exit")
           if ($LASTEXITCODE -ne 0) { throw "No compiló el arnés $name" }
           $compilerReceipt = Get-Content (Join-Path $lab "$name-compile.log")
           if ($name -eq 'listener') {
               $inputs = @{
                   Declarations = (Join-Path $out 'ListenerLifecycle.cs')
                   Fixture = (Join-Path $root 'tests/desktop/bridge_tcp_lifecycle/Loopback.cs')
               }
           } else {
               $inputs = @{
                   Declarations = (Join-Path $out 'Declarations.cs')
                   Fixture = (Join-Path $root 'tests/desktop/d02_late_segment/Replay.cs')
               }
           }
           foreach ($key in $inputs.Keys) {
               $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $inputs[$key]).Hash.ToLowerInvariant()
               if (@($compilerReceipt -ceq ("${key}_sha256=" + $hash)).Count -ne 1) {
                   throw "Huella inesperada en $name para el insumo $key"
               }
           }
           $exe = Join-Path $out 'Replay.exe'
           $stdout = Join-Path $lab "$name.stdout.log"
           $stderr = Join-Path $lab "$name.stderr.log"
           (Get-FileHash -Algorithm SHA256 -LiteralPath $exe).Hash |
               Set-Content (Join-Path $lab "$name.sha256")
           $p = Start-Process -FilePath $exe -PassThru -NoNewWindow `
               -RedirectStandardOutput $stdout -RedirectStandardError $stderr
           if (-not $p.WaitForExit(30000)) {
               Stop-Process -InputObject $p -ErrorAction SilentlyContinue
               $null = $p.WaitForExit(5000)
               'TIMEOUT' | Set-Content (Join-Path $lab "$name.exit")
               throw "Tiempo agotado en $name"
           }
           $p.ExitCode | Set-Content (Join-Path $lab "$name.exit")
           $passed = @(Select-String -Path $stdout -Pattern '^PASS ')
           $uniquePassed = @($passed.Line | Sort-Object -CaseSensitive -Unique)
           $failed = @(Select-String -Path $stdout -Pattern '^FAIL(?:\s|$)')
           if ($p.ExitCode -ne 0 -or $passed.Count -ne $count -or
               $uniquePassed.Count -ne $count -or $failed.Count -ne 0 -or
               (Get-Item -LiteralPath $stderr).Length -ne 0) {
               throw "Salida inesperada en $name"
           }
       }
   } finally {
       $env:TEMP = $oldTemp
       $env:TMP = $oldTmp
   }

Una etiqueta PASS repetida no sustituye un caso faltante. Conserva las
etiquetas exactas y el recibo de ambos archivos C# de
cada arnés, no sólo el total ni la huella del ejecutable. Compilar el fixture
no es ejecutar net48. El recibo ``COMPILED_NOT_RUN`` sólo acredita
compilación; registra por separado salida y etiquetas de ``Replay.exe``.
Si faltan los insumos, registra ``NOT_RUN``; no
uses otro runtime como sustituto.

BrightScript, FFmpeg, entrega HLS y huellas
------------------------------------------

Selecciona binarios FFmpeg y FFprobe comprobados, con ``libx264`` y AAC.
El ejecutor lanza ambos procesos con plazos, genera video de patrones y
silencio, sirve los recursos terminados sólo en ``127.0.0.1`` y limpia
sus temporales. No observa el cambio de nombre mientras FFmpeg escribe;
el observador Linux de ``bridge_hls_publication`` no acredita ese orden
en NTFS. El criterio de sesión real con FFmpeg y WinForms queda abierto.

.. code-block:: powershell

   $brs = (Resolve-Path 'C:\XPR-tools\brs\node_modules\brs\bin\cli.js').Path
   $bsc = (Resolve-Path 'C:\XPR-tools\bsc').Path
   $ffmpeg = (Resolve-Path 'C:\XPR-tools\ffmpeg\bin\ffmpeg.exe').Path
   $ffprobe = (Resolve-Path 'C:\XPR-tools\ffmpeg\bin\ffprobe.exe').Path
   Get-FileHash -Algorithm SHA256 -LiteralPath $ffmpeg,$ffprobe |
       Format-List | Out-File (Join-Path $lab 'media-tools.txt')
   if ((node --version) -ne 'v22.16.0') { throw 'Node incorrecto' }
   if ((node $brs --version) -ne '0.45.0') { throw 'brs incorrecto' }
   node build/roku/compile_sources.mjs --toolchain $bsc > (Join-Path $lab 'roku-source.log')
   $LASTEXITCODE | Set-Content (Join-Path $lab 'roku-source.exit')
   if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación de fuentes Roku' }
   node build/roku-only/hls/run_direct_media.mjs $brs $ffmpeg $ffprobe > `
       (Join-Path $lab 'media-loopback.json')
   $LASTEXITCODE | Set-Content (Join-Path $lab 'media-loopback.exit')
   if ($LASTEXITCODE -ne 0) { throw 'Falló el control HTTP/media' }
   python -B build/source_identity.py $root $head xupertv-desktop/bridge/XuperTvBridge.cs > `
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
