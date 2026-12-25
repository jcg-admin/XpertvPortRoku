# Ejecutar sólo en una VM o un escritorio Windows autorizado y aislado.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$KitDirectory,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(15, 3600)][int]$TimeoutSeconds = 300
)
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Windows is required' }
$release = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release).Release
if ($release -lt 528040) { throw '.NET Framework 4.8 or later is required' }
$kit = (Resolve-Path -LiteralPath $KitDirectory).Path
$output = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $output) { throw 'Use a new output directory' }
$root = [IO.Path]::GetPathRoot($output)
if ($root -notmatch '^[A-Za-z]:\\$') { throw 'Use a local NTFS volume, not a UNC path' }
$parent = Split-Path -Parent $output
while ($parent -and (Test-Path -LiteralPath $parent)) {
    $entry = Get-Item -LiteralPath $parent -Force
    if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Output cannot be below a Windows reparse point'
    }
    if ($parent -eq $root) { break }
    $parent = Split-Path -Parent $parent
}
if (-not (Test-Path -LiteralPath (Split-Path -Parent $output) -PathType Container)) {
    throw 'Create an approved parent output directory first'
}
$volume = Get-Volume -DriveLetter $root.Substring(0, 1)
if ($volume.FileSystem -ne 'NTFS') { throw 'NTFS is required' }
$metadata = Get-Content -LiteralPath (Join-Path $kit 'native-kit.json') -Raw | ConvertFrom-Json
$exe = Join-Path $kit 'DesktopCharacterization.exe'
if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $metadata.executable_sha256) {
    throw 'Executable SHA-256 mismatch'
}
$catalog = Join-Path $kit 'expected-cases.txt'
if ((Get-FileHash -LiteralPath $catalog -Algorithm SHA256).Hash -ne $metadata.catalog_sha256) {
    throw 'Case catalog SHA-256 mismatch'
}
$names = @(Get-Content -LiteralPath $catalog)
if ($names.Count -ne $metadata.case_count -or @($names | Sort-Object -Unique).Count -ne $names.Count) {
    throw 'Incomplete or duplicated case catalog'
}
$fixtures = Join-Path $kit 'fixtures'
foreach ($property in $metadata.fixtures.PSObject.Properties) {
    if ($property.Name -notmatch '^[A-Za-z0-9_.-]+\.zip$') { throw 'Invalid fixture name' }
    if ((Get-FileHash -LiteralPath (Join-Path $fixtures $property.Name) -Algorithm SHA256).Hash -ne $property.Value) {
        throw "Fixture SHA-256 mismatch: $($property.Name)"
    }
}
$tmp = Join-Path $output 'tmp'
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
$previousTemp = $env:TEMP
$previousTmp = $env:TMP
$previousWire = $env:XPR_BRIDGE_WIRE_OUT
try {
    $env:TEMP = $tmp; $env:TMP = $tmp; $env:XPR_BRIDGE_WIRE_OUT = $null
    $os = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, OSArchitecture
    @{
        net48_release = $release
        file_system = $volume.FileSystem
        os = $os
        revision = $metadata.revision
        executable_sha256 = $metadata.executable_sha256
        catalog_sha256 = $metadata.catalog_sha256
        expected_cases = $metadata.case_count
        timeout_seconds = $TimeoutSeconds
    } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $output 'environment.json') -Encoding UTF8
    # No activar tráfico externo; el arnés usa dobles y archivos sintéticos.
    $start = @{
        FilePath = $exe
        ArgumentList = ('"' + $fixtures + '"')
        WorkingDirectory = $output
        RedirectStandardOutput = (Join-Path $output 'stdout.log')
        RedirectStandardError = (Join-Path $output 'stderr.log')
    }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process @start -PassThru
    $timedOut = -not $proc.WaitForExit($TimeoutSeconds * 1000)
    $terminationError = $null
    if ($timedOut -and -not $proc.HasExited) {
        # El proceso puede salir entre WaitForExit y Kill; conservar el acta.
        try {
            $proc.Kill()
            if (-not $proc.WaitForExit(5000)) { $terminationError = 'Process did not exit after termination' }
        } catch {
            if (-not $proc.HasExited) { $terminationError = $_.Exception.Message }
        }
    }
    $watch.Stop()
    $code = if ($timedOut) { 124 } else { $proc.ExitCode }
    $code | Set-Content -LiteralPath (Join-Path $output 'exit-code.txt') -Encoding ASCII
    # Validar después del límite, incluso con una transcripción parcial.
    $verify = $null
    $validatorTerminationError = $null
    if ($proc.HasExited) {
        $catalogArg = '"' + $catalog + '"'
        $outArg = '"' + $start.RedirectStandardOutput + '"'
        $errArg = '"' + $start.RedirectStandardError + '"'
        $validator = @{
            FilePath = $exe
            ArgumentList = @('--verify-native-results', $catalogArg, $outArg, $errArg, "$code")
            WorkingDirectory = $output
            RedirectStandardOutput = (Join-Path $output 'case-results.log')
            RedirectStandardError = (Join-Path $output 'case-validation-errors.log')
        }
        $parser = Start-Process @validator -PassThru
        if ($parser.WaitForExit(15000)) { $verify = $parser.ExitCode }
        else {
            $verify = 125
            if (-not $parser.HasExited) {
                try { $parser.Kill(); [void]$parser.WaitForExit(5000) }
                catch { if (-not $parser.HasExited) { $validatorTerminationError = $_.Exception.Message } }
            }
        }
    }
    @{
        elapsed_ms = $watch.ElapsedMilliseconds
        timed_out = $timedOut
        execution_exit = $code
        verification_exit = $verify
        termination_error = $terminationError
        validator_termination_error = $validatorTerminationError
    } | ConvertTo-Json -Compress | Set-Content -LiteralPath (Join-Path $output 'run-result.json') -Encoding UTF8
    if ($timedOut) { exit 124 }
    if ($null -eq $verify) { exit 3 }
    exit $verify
} finally {
    $env:TEMP = $previousTemp; $env:TMP = $previousTmp; $env:XPR_BRIDGE_WIRE_OUT = $previousWire
}
