<#
.SYNOPSIS
  Run WatchAuth Spring Boot on Windows (parity with run-dev.sh on macOS).

.DESCRIPTION
  Uses JAVA_HOME if set; otherwise searches common JDK 17 install locations.
  Passes any extra args to Spring Boot, e.g.:
    .\run-dev.ps1 -- --server.port=8081

.EXAMPLE
  .\run-dev.ps1
  .\run-dev.ps1 -- --server.port=8081
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $SpringArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Test-JavaHome {
    param([string] $HomePath)
    $java = Join-Path $HomePath 'bin\java.exe'
    return (Test-Path -LiteralPath $java)
}

$javaHome = $null
foreach ($h in @($env:JAVA_HOME, $env:JAVA_HOME_17)) {
    if (-not [string]::IsNullOrWhiteSpace($h) -and (Test-JavaHome $h)) {
        $javaHome = $h
        break
    }
}

if (-not $javaHome) {
    $vendorRoots = @(
        (Join-Path $env:ProgramFiles 'Eclipse Adoptium'),
        (Join-Path $env:ProgramFiles 'Microsoft'),
        (Join-Path $env:ProgramFiles 'Java'),
        (Join-Path $env:ProgramFiles 'Amazon Corretto')
    )
    foreach ($root in $vendorRoots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $jdkDir = Get-ChildItem -Path $root -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match 'jdk' -and $_.Name -match '17' } |
            Sort-Object Name -Descending |
            Select-Object -First 1
        if ($jdkDir -and (Test-JavaHome $jdkDir.FullName)) {
            $javaHome = $jdkDir.FullName
            break
        }
    }
}

if (-not $javaHome) {
    Write-Error @"
JDK 17 not found. Install Temurin 17 or Microsoft Build of OpenJDK 17, then either:
  set JAVA_HOME to the JDK folder (must contain bin\java.exe), or
  re-run after installing to a default path under Program Files.
"@
    exit 1
}

$env:JAVA_HOME = $javaHome
$env:Path = "$(Join-Path $javaHome 'bin');$env:Path"

Write-Host "Using JAVA_HOME=$javaHome" -ForegroundColor Cyan
& java -version

# In StrictMode, $null.Count throws. Treat null/empty as "no args".
if (-not $SpringArgs -or $SpringArgs.Count -eq 0) {
    mvn spring-boot:run
}
else {
    # Single -D value; spaces inside must be passed as one property (same idea as run-dev.sh).
    $joined = $SpringArgs -join ' '
    mvn spring-boot:run "-Dspring-boot.run.arguments=$joined"
}
