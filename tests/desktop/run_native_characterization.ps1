# Ejecutar sólo en una VM o un escritorio Windows autorizado y aislado.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$KitDirectory,
    [Parameter(Mandatory)][string]$OutputDirectory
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
$volume = Get-Volume -DriveLetter $root.Substring(0, 1)
if ($volume.FileSystem -ne 'NTFS') { throw 'NTFS is required' }
$metadata = Get-Content -LiteralPath (Join-Path $kit 'native-kit.json') -Raw | ConvertFrom-Json
$exe = Join-Path $kit 'DesktopCharacterization.exe'
if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $metadata.executable_sha256) {
    throw 'Executable SHA-256 mismatch'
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
    } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $output 'environment.json') -Encoding UTF8
    # No activar tráfico externo; el arnés usa dobles y archivos sintéticos.
    $start = @{
        FilePath = $exe
        ArgumentList = ('"' + $fixtures + '"')
        WorkingDirectory = $output
        RedirectStandardOutput = (Join-Path $output 'stdout.log')
        RedirectStandardError = (Join-Path $output 'stderr.log')
    }
    $proc = Start-Process @start -Wait -PassThru
    $proc.ExitCode | Set-Content -LiteralPath (Join-Path $output 'exit-code.txt') -Encoding ASCII
    exit $proc.ExitCode
} finally {
    $env:TEMP = $previousTemp; $env:TMP = $previousTmp; $env:XPR_BRIDGE_WIRE_OUT = $previousWire
}
