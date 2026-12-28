# Verificacion local offline: no construye ni ejecuta el producto.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$ExpectedRevision,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$SdkArchive,
    [Parameter(Mandatory)][string]$Net48Package,
    [Parameter(Mandatory)][string]$Python,
    [switch]$OfflineConfirmed,
    [ValidateSet('References','NativeHarnesses')][string[]]$Scope = @('References','NativeHarnesses'),
    [ValidateSet('Listener','Session')][string[]]$Harness = @()
)
$ErrorActionPreference = 'Stop'

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-VerifiedPythonInput([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:[\\/]' -or [IO.Path]::GetExtension($Path) -ine '.exe') {
        throw 'Python must be an absolute local .exe path from a trusted installation'
    }
    $canonical = [IO.Path]::GetFullPath($Path).Replace('/', '\')
    if ($canonical -match '\\Microsoft\\WindowsApps\\') {
        throw 'Python WindowsApps alias is not accepted; use the trusted interpreter executable'
    }
    try {
        $resolved = (Resolve-Path -LiteralPath $canonical -ErrorAction Stop).ProviderPath
        $entry = Get-Item -LiteralPath $resolved -ErrorAction Stop
        $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($resolved))
    } catch {
        throw 'Python executable is missing or unreadable; use the trusted interpreter executable'
    }
    if ($resolved -match '\\Microsoft\\WindowsApps\\') {
        throw 'Python WindowsApps alias is not accepted; use the trusted interpreter executable'
    }
    if ($resolved -notmatch '^[A-Za-z]:\\' -or $drive.DriveType -ne 'Fixed' -or
        $entry.PSIsContainer -or ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Python must be a real executable on a fixed local volume'
    }
    try {
        $fileHash = Get-FileHash -LiteralPath $resolved -Algorithm SHA256 -ErrorAction Stop
        $digest = $fileHash.Hash
    } catch {
        throw 'Python executable SHA-256 unavailable; verify that the interpreter is readable'
    }
    if ($digest -isnot [string] -or $digest -notmatch '^[a-fA-F0-9]{64}$') {
        throw 'Python executable SHA-256 unavailable; verify that the interpreter is readable'
    }
    [pscustomobject]@{ path = $resolved; sha256 = $digest.ToLowerInvariant() }
}

function Invoke-VerificationProcess([string]$Executable, [string[]]$Arguments, [string]$Name, [int]$Seconds) {
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = $Executable
    # Escapar comillas y diagonales finales segun las reglas argv de Windows.
    $start.Arguments = ($Arguments | ForEach-Object {
        '"' + (($_ -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
    }) -join ' '
    $start.WorkingDirectory = $repo
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $start
    $code = 'NOT_STARTED'
    $started = $false
    $outFile = $null
    $errFile = $null
    try {
        $outFile = [IO.File]::Open((Join-Path $lab "$Name.stdout.log"), 'CreateNew', 'Write', 'Read')
        $errFile = [IO.File]::Open((Join-Path $lab "$Name.stderr.log"), 'CreateNew', 'Write', 'Read')
        if (-not $process.Start()) { throw "Could not start $Name" }
        $started = $true
        $code = 'EXIT_CODE_UNKNOWN'
        $null = $process.Handle
        # Drenar ambas tuberias como bytes incluso antes de que termine el hijo.
        $stdout = $process.StandardOutput.BaseStream.CopyToAsync($outFile)
        $stderr = $process.StandardError.BaseStream.CopyToAsync($errFile)
        if (-not $process.WaitForExit($Seconds * 1000)) {
            $code = 'TIMEOUT'
            try { if (-not $process.HasExited) { $process.Kill() } }
            catch { if (-not $process.HasExited) { throw } }
            if (-not $process.WaitForExit(5000)) { throw "$Name did not exit after termination" }
        }
        if ($code -ne 'TIMEOUT') {
            $exitCode = $process.ExitCode
            if ($exitCode -isnot [int]) { throw "Exit code unavailable for $Name" }
        }
        if ($code -ne 'TIMEOUT') { $code = 'CAPTURE_INCOMPLETE' }
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($stdout, $stderr), 5000)) {
            throw "$Name output capture did not finish"
        }
        $outFile.Flush()
        $errFile.Flush()
        if ($code -ne 'TIMEOUT') { $code = $exitCode }
    } finally {
        try {
            if ($started -and -not $process.HasExited) {
                try { $process.Kill(); [void]$process.WaitForExit(5000) }
                catch { if (-not $process.HasExited) { Write-Warning "Could not terminate $Name" } }
            }
        } finally {
            $process.Dispose()
            if ($null -ne $outFile) { $outFile.Dispose() }
            if ($null -ne $errFile) { $errFile.Dispose() }
            $code | Set-Content -LiteralPath (Join-Path $lab "$Name.exit") -Encoding ASCII
        }
    }
    if ($code -ne 0) { throw "$Name exited with $code" }
}

function Get-VerifiedHead {
    $head = & git -C $repo rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $head -cne $ExpectedRevision) { throw 'Unexpected Git revision' }
    $dirty = & git -C $repo status --porcelain --untracked-files=all
    if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Git worktree is not clean' }
    $head
}

if ($Scope.Count -eq 0) { throw 'Select at least one verification scope' }
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Windows is required' }
if (-not [Environment]::Is64BitProcess -or -not [Environment]::Is64BitOperatingSystem) {
    throw '64-bit Windows PowerShell process is required'
}
if (-not $OfflineConfirmed) { throw 'Confirm offline isolation before executing' }
if (@($Scope | Sort-Object -Unique).Count -ne $Scope.Count) { throw 'Duplicate verification scope' }
$selectedHarnesses = @()
if ($PSBoundParameters.ContainsKey('Harness')) {
    if ($Scope -notcontains 'NativeHarnesses') {
        throw 'Harness selection requires NativeHarnesses scope'
    }
    if ($Harness.Count -eq 0 -or @($Harness | Sort-Object -Unique).Count -ne $Harness.Count) {
        throw 'Duplicate native harness selection or empty selection'
    }
    $selectedHarnesses = @($Harness | ForEach-Object { $_.ToLowerInvariant() })
} elseif ($Scope -contains 'NativeHarnesses') {
    $selectedHarnesses = @('listener','session')
}
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).ProviderPath
$head = Get-VerifiedHead
$lab = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$parent = Split-Path -Parent $lab
if (Test-Path -LiteralPath $lab) { throw 'Use a new output directory' }
if ($lab.StartsWith($repo.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Keep the output outside the worktree'
}
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw 'Use an existing output parent' }
$driveRoot = [IO.Path]::GetPathRoot($lab)
if ($driveRoot -notmatch '^[A-Za-z]:\\$') { throw 'Use a fixed local NTFS volume' }
$drive = [IO.DriveInfo]::new($driveRoot)
if ($drive.DriveType -ne 'Fixed' -or $drive.DriveFormat -ne 'NTFS') { throw 'Use a fixed local NTFS volume' }
while ($parent) {
    if ((Get-Item -LiteralPath $parent -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Output path must not traverse a reparse point'
    }
    if ($parent -eq $driveRoot) { break }
    $parent = Split-Path -Parent $parent
}

$release = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release).Release
if ($release -isnot [int] -or $release -lt 528040) { throw '.NET Framework 4.8 or later is required' }
$archive = (Resolve-Path -LiteralPath $SdkArchive).ProviderPath
$pythonInput = Get-VerifiedPythonInput $Python
$pythonExe = $pythonInput.path
$package = (Resolve-Path -LiteralPath $Net48Package).ProviderPath
foreach ($file in @($archive, $package)) {
    if ($file -notmatch '^[A-Za-z]:\\' -or -not (Test-Path -LiteralPath $file -PathType Leaf) -or
        [IO.DriveInfo]::new([IO.Path]::GetPathRoot($file)).DriveType -ne 'Fixed') {
        throw 'Provide local Windows tools and archives'
    }
}
$sdkPinFile = Join-Path $repo 'build/toolchain/downloads.sha512'
$sdkPin = @(Select-String -LiteralPath $sdkPinFile -Pattern '^([a-f0-9]{128})  dotnet-sdk-8\.0\.428-win-x64\.zip$')
if ($sdkPin.Count -ne 1) { throw 'Missing or ambiguous Windows SDK pin' }
$expectedSdk = $sdkPin[0].Matches[0].Groups[1].Value
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA512).Hash.ToLowerInvariant() -cne $expectedSdk) {
    throw 'Windows SDK archive SHA-512 mismatch'
}
$pinFile = Join-Path $repo 'build/toolchain/downloads.sha256'
$pin = @(Select-String -LiteralPath $pinFile -Pattern '^([a-f0-9]{64})  net48\.nupkg$')
if ($pin.Count -ne 1) { throw 'Missing or ambiguous net48 pin' }
$expectedPackage = $pin[0].Matches[0].Groups[1].Value
if ((Get-Sha256 $package) -cne $expectedPackage) { throw 'net48 package SHA-256 mismatch' }

New-Item -ItemType Directory -Path $lab | Out-Null
$receipt = [ordered]@{
    schema_version = 1
    stage = 'windows-local-verification'
    revision = $head
    platform = [Environment]::OSVersion.VersionString
    filesystem = $drive.DriveFormat
    net48_release = $release
    sdk_version = '8.0.428'
    sdk_archive_sha512 = $expectedSdk
    python_sha256 = $pythonInput.sha256
    net48_package_sha256 = $expectedPackage
    offline = 'OPERATOR_CONFIRMED'
    scope = $Scope
    harnesses = $selectedHarnesses
    references = 'NOT_RUN'
    listener = 'NOT_RUN'
    session = 'NOT_RUN'
    physical = 'NOT_RUN'
    product_build = 'NOT_RUN'
    result = 'INCOMPLETE'
}
$stage = 'setup'
$phase = 'setup'
$sdk = Join-Path $lab 'sdk'
$dotnet = Join-Path $sdk 'dotnet.exe'
$msbuild = Join-Path $sdk 'sdk\8.0.428\MSBuild.dll'
$csc = Join-Path $sdk 'sdk\8.0.428\Roslyn\bincore\csc.dll'
$original = @{}
$settings = @{
    TEMP = $lab
    TMP = $lab
    DOTNET_ROOT = $sdk
    DOTNET_CLI_HOME = (Join-Path $lab 'home')
    NUGET_PACKAGES = (Join-Path $lab 'packages')
    DOTNET_MULTILEVEL_LOOKUP = '0'
    DOTNET_CLI_TELEMETRY_OPTOUT = '1'
    DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE = 'true'
    MSBuildEnableWorkloadResolver = 'false'
    XprDesktopBuildAuthorized = 'false'
    MSBUILDDISABLENODEREUSE = '1'
    DOTNET_NOLOGO = '1'
}
try {
    foreach ($key in $settings.Keys) {
        $original[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, $settings[$key], 'Process')
    }
    $localPackage = Join-Path $lab 'verified-net48.nupkg'
    $localArchive = Join-Path $lab 'verified-sdk.zip'
    Copy-Item -LiteralPath $package -Destination $localPackage
    Copy-Item -LiteralPath $archive -Destination $localArchive
    if ((Get-Sha256 $localPackage) -cne $expectedPackage -or
        (Get-FileHash -LiteralPath $localArchive -Algorithm SHA512).Hash.ToLowerInvariant() -cne $expectedSdk) {
        throw 'Copied archive hash mismatch'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $unpacked = Join-Path $lab 'net48'
    [IO.Compression.ZipFile]::ExtractToDirectory($localPackage, $unpacked)
    [IO.Compression.ZipFile]::ExtractToDirectory($localArchive, $sdk)
    $receipt.dotnet_sha256 = Get-Sha256 $dotnet
    $receipt.msbuild_sha256 = Get-Sha256 $msbuild
    $receipt.csc_sha256 = Get-Sha256 $csc
    $refRoot = Join-Path $unpacked 'build'
    $refs = Join-Path $refRoot '.NETFramework\v4.8'
    if (-not (Test-Path -LiteralPath (Join-Path $refs 'mscorlib.dll') -PathType Leaf)) {
        throw 'Verified package is missing net48 reference assemblies'
    }
    Invoke-VerificationProcess $dotnet @('--version') 'sdk-version' 30
    if ((Get-Content -Raw -LiteralPath (Join-Path $lab 'sdk-version.stdout.log')).Trim() -cne '8.0.428') {
        throw 'The isolated project requires SDK 8.0.428'
    }

    if ($Scope -contains 'References') {
        $stage = 'references'
        $phase = 'references'
        foreach ($directory in 'feed','packages','obj','products') {
            New-Item -ItemType Directory -Force -Path (Join-Path $lab $directory) | Out-Null
        }
        $config = Join-Path $lab 'NuGet.Config'
        '<configuration><packageSources><clear/></packageSources><auditSources><clear/></auditSources></configuration>' |
            Set-Content -LiteralPath $config -Encoding ASCII
        $project = Join-Path $repo 'xupertv-desktop/bridge/XuperTvBridge.csproj'
        $common = @($msbuild, $project, '-nologo', '-nr:false',
            "-p:FrameworkPathOverride=$refs", "-p:TargetFrameworkRootPath=$refRoot/",
            "-p:RestoreConfigFile=$config", "-p:RestoreSources=$lab/feed",
            '-p:RestoreFallbackFolders=', '-p:NuGetAudit=false',
            "-p:BaseIntermediateOutputPath=$lab/obj/", "-p:OutputPath=$lab/products/",
            '-p:ImportDirectoryBuildProps=false', '-p:ImportDirectoryBuildTargets=false')
        Invoke-VerificationProcess $dotnet ($common + '-t:Restore') 'restore' 120
        Invoke-VerificationProcess $dotnet ($common + @('-t:ResolveReferences','-getItem:ReferencePath')) 'references' 120
        $json = Get-Content -Raw -LiteralPath (Join-Path $lab 'references.stdout.log') | ConvertFrom-Json
        $resolved = @($json.Items.ReferencePath)
        if ($resolved.Count -ne 12 -or @($resolved.FullPath | Sort-Object -Unique).Count -ne 12) {
            throw 'Expected twelve distinct reference paths'
        }
        $prefix = [IO.Path]::GetFullPath($refs).TrimEnd('\') + '\'
        $referenceHashes = foreach ($item in $resolved) {
            $path = [IO.Path]::GetFullPath($item.FullPath)
            if (-not $path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
                throw 'Reference outside the pinned set'
            }
            [ordered]@{ name = (Split-Path -Leaf $path); sha256 = (Get-Sha256 $path) }
        }
        ConvertTo-Json -InputObject @($referenceHashes) | Set-Content -LiteralPath (Join-Path $lab 'reference-hashes.json')
        if (@(Get-ChildItem -LiteralPath (Join-Path $lab 'products') -Force).Count -ne 0 -or
            @(Get-ChildItem -LiteralPath (Join-Path $lab 'obj') -Recurse -File | Where-Object { $_.Extension -in '.exe','.dll' }).Count -ne 0) {
            throw 'Unexpected product output'
        }
        $receipt.references = 'PASS'
    }

    if ($Scope -contains 'NativeHarnesses') {
        foreach ($name in $selectedHarnesses) {
            $stage = $name
            $phase = 'harness_compile'
            $output = Join-Path $lab $name
            if ($name -eq 'listener') {
                $test = 'tests/desktop/bridge_tcp_lifecycle'
                $options = @('--loopback')
                $cases = 9
                $declarations = Join-Path $output 'ListenerLifecycle.cs'
                $fixture = Join-Path $repo "$test/Loopback.cs"
            } else {
                $test = 'tests/desktop/d02_late_segment'
                $options = @()
                $cases = 31
                $declarations = Join-Path $output 'Declarations.cs'
                $fixture = Join-Path $repo "$test/Replay.cs"
            }
            $arguments = @('-B', (Join-Path $repo "$test/replay.py"), $sdk, $output) + $options + @('--net48-references', $refs)
            Invoke-VerificationProcess $pythonExe $arguments "$name-compile" 90
            $lines = @(Get-Content -LiteralPath (Join-Path $lab "$name-compile.stdout.log"))
            if (@($lines -cmatch '^COMPILED_NOT_RUN: net48 ').Count -ne 1 -or
                @($lines -ceq ('Declarations_sha256=' + (Get-Sha256 $declarations))).Count -ne 1 -or
                @($lines -ceq ('Fixture_sha256=' + (Get-Sha256 $fixture))).Count -ne 1) {
                throw "Invalid fixture compilation receipt: $name"
            }
            $receipt[$name] = 'COMPILED_NOT_RUN'
            $exe = Join-Path $output 'Replay.exe'
            Get-Sha256 $exe | Set-Content -LiteralPath (Join-Path $lab "$name.sha256")
            $receipt[$name] = 'RUN_INCOMPLETE'
            $phase = 'harness_execution'
            # Capturar desde Python solo la ejecucion nativa del arnes.
            $capture = Join-Path $PSScriptRoot 'harness_process.py'
            & $pythonExe -B $capture $repo $lab $name 30 $exe
            $captureExit = $LASTEXITCODE
            $childExit = Get-Content -Raw -LiteralPath (Join-Path $lab "$name.exit")
            if ($captureExit -isnot [int] -or $captureExit -ne 0 -or $childExit.Trim() -cne '0') {
                throw "Native harness did not return confirmed success: $name"
            }
            $phase = 'harness_transcript'
            $run = @(Get-Content -LiteralPath (Join-Path $lab "$name.stdout.log"))
            $passed = @($run -cmatch '^PASS ')
            if ($passed.Count -ne $cases -or @($passed | Sort-Object -CaseSensitive -Unique).Count -ne $cases -or
                @($run -cmatch '^FAIL(?:\s|$)').Count -ne 0 -or
                (Get-Item -LiteralPath (Join-Path $lab "$name.stderr.log")).Length -ne 0) {
                throw "Unexpected native case transcript: $name"
            }
            $receipt[$name] = 'PASS'
        }
    }
    $stage = 'final_git_check'
    $phase = 'final_git_check'
    $null = Get-VerifiedHead
    $receipt.result = 'PASS'
} catch {
    $receipt.result = 'FAIL'
    if ($stage -in @('references','listener','session')) { $receipt[$stage] = 'FAIL' }
    $receipt.failure_step = $stage
    $receipt.failure_phase = $phase
    $receipt.failure = $_.Exception.Message
    throw
} finally {
    foreach ($key in $original.Keys) {
        [Environment]::SetEnvironmentVariable($key, $original[$key], 'Process')
    }
    $receipt | ConvertTo-Json -Depth 4 |
        Set-Content -LiteralPath (Join-Path $lab 'verification-receipt.json') -Encoding UTF8
}
