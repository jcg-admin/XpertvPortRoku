# Recuperacion de la campana 0007: captura de proceso sin perder ExitCode.
# Ejecutar solo en una VM o escritorio Windows autorizado y aislado.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$KitDirectory,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateRange(15, 3600)][int]$TimeoutSeconds = 300
)
$ErrorActionPreference = 'Stop'

# Mantener el mismo objeto Process y su handle hasta leer ExitCode.
# Las dos tuberias se drenan simultaneamente y se guardan como bytes.
function Invoke-CapturedProcess {
    param(
        [string]$FilePath,
        [string[]]$ArgumentList,
        [string]$WorkingDirectory,
        [string]$RedirectStandardOutput,
        [string]$RedirectStandardError,
        [int]$TimeoutMilliseconds
    )
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $FilePath
    $startInfo.Arguments = $ArgumentList -join ' '
    $startInfo.WorkingDirectory = $WorkingDirectory
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    $stdoutFile = $null
    $stderrFile = $null
    $timedOut = $false
    $exited = $false
    $exitCode = $null
    $captureComplete = $false
    $captureError = $null
    $terminationError = $null
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        $stdoutFile = [IO.File]::Open($RedirectStandardOutput, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        $stderrFile = [IO.File]::Open($RedirectStandardError, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        if (-not $process.Start()) { throw 'Could not start native process' }
        $stdoutCopy = $process.StandardOutput.BaseStream.CopyToAsync($stdoutFile)
        $stderrCopy = $process.StandardError.BaseStream.CopyToAsync($stderrFile)
        $timedOut = -not $process.WaitForExit($TimeoutMilliseconds)
        if ($timedOut) {
            try {
                if (-not $process.HasExited) { $process.Kill() }
                if (-not $process.WaitForExit(5000)) {
                    $terminationError = 'Process did not exit after termination'
                }
            } catch {
                if (-not $process.HasExited) { $terminationError = $_.Exception.Message }
            }
        }
        $exited = $process.HasExited
        if ($exited) {
            $exitCode = $process.ExitCode
            if ($null -eq $exitCode) { $captureError = 'Process exit code is unavailable' }
        }
        $copies = [System.Threading.Tasks.Task[]]@($stdoutCopy, $stderrCopy)
        $captureComplete = [System.Threading.Tasks.Task]::WaitAll($copies, 5000)
        if (-not $captureComplete) { $captureError = 'Output stream capture did not complete' }
        $stdoutFile.Flush()
        $stderrFile.Flush()
    } catch {
        $captureError = $_.Exception.Message
        # En caso de un error de captura no dejar ejecutando el proceso.
        try {
            if (-not $process.HasExited) {
                $process.Kill()
                [void]$process.WaitForExit(5000)
            }
        } catch {
            $terminationError = $_.Exception.Message
        }
        $captureComplete = $false
    } finally {
        $watch.Stop()
        $process.Dispose()
        if ($null -ne $stdoutFile) { $stdoutFile.Dispose() }
        if ($null -ne $stderrFile) { $stderrFile.Dispose() }
    }
    return [pscustomobject]@{
        elapsed_ms = $watch.ElapsedMilliseconds
        timed_out = $timedOut
        exited = $exited
        exit_code = $exitCode
        capture_complete = $captureComplete
        capture_error = $captureError
        termination_error = $terminationError
    }
}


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
$originalRunner = Join-Path $kit 'run_native_characterization.ps1'
if ((Get-FileHash -LiteralPath $originalRunner -Algorithm SHA256).Hash -ne $metadata.runner_sha256) {
    throw 'Original kit runner SHA-256 mismatch'
}
$recoveryRunnerSha = (Get-FileHash -LiteralPath $PSCommandPath -Algorithm SHA256).Hash.ToLowerInvariant()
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
        original_runner_sha256 = $metadata.runner_sha256
        recovery_runner_sha256 = $recoveryRunnerSha
        capture_method = 'System.Diagnostics.Process'
    } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $output 'environment.json') -Encoding UTF8
    # No activar tráfico externo; el arnés usa dobles y archivos sintéticos.
    $start = @{
        FilePath = $exe
        ArgumentList = ('"' + $fixtures + '"')
        WorkingDirectory = $output
        RedirectStandardOutput = (Join-Path $output 'stdout.log')
        RedirectStandardError = (Join-Path $output 'stderr.log')
    }
    $run = Invoke-CapturedProcess @start -TimeoutMilliseconds ($TimeoutSeconds * 1000)
    $code = if ($run.timed_out) { 124 } else { $run.exit_code }
    $exitPath = Join-Path $output 'exit-code.txt'
    if ($null -eq $code) {
        [IO.File]::WriteAllText($exitPath, '')
    } else {
        $code | Set-Content -LiteralPath $exitPath -Encoding ASCII
    }
    # No deducir el codigo de salida a partir de las lineas PASS.
    $verify = $null
    $validatorRun = $null
    if ($run.exited -and $run.capture_complete -and $null -ne $code -and $null -eq $run.capture_error) {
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
        $validatorRun = Invoke-CapturedProcess @validator -TimeoutMilliseconds 15000
        if ($validatorRun.timed_out) { $verify = 125 }
        elseif ($validatorRun.exited -and $validatorRun.capture_complete -and $null -eq $validatorRun.capture_error) {
            $verify = $validatorRun.exit_code
        }
    }
    @{
        elapsed_ms = $run.elapsed_ms
        timed_out = $run.timed_out
        execution_exit = $code
        verification_exit = $verify
        termination_error = $run.termination_error
        capture_method = 'System.Diagnostics.Process'
        execution_capture = $run
        validator_capture = $validatorRun
    } | ConvertTo-Json -Depth 5 -Compress | Set-Content -LiteralPath (Join-Path $output 'run-result.json') -Encoding UTF8
    if ($run.timed_out) { exit 124 }
    if ($null -eq $code -or $null -eq $verify -or -not $run.capture_complete -or $null -ne $run.capture_error) { exit 3 }
    exit $verify
} finally {
    $env:TEMP = $previousTemp; $env:TMP = $previousTmp; $env:XPR_BRIDGE_WIRE_OUT = $previousWire
}
