<#
.SYNOPSIS
  Download Maven and Gradle dependencies for Java projects under fabric-samples.

.DESCRIPTION
  Runs `mvn dependency:resolve` for each pom.xml and `gradlew.bat dependencies`
  for each Gradle wrapper (Windows). Safe to re-run; uses local caches (~/.m2, ~/.gradle).

.EXAMPLE
  cd fabric-samples
  .\scripts\windows\download-maven-gradle-deps.ps1
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $root

$mvnDirs = @(
    'watchauth-backend',
    'watchauth-chaincode-java',
    'asset-transfer-basic\application-gateway-java',
    'asset-transfer-events\application-gateway-java',
    'off_chain_data\application-java\app'
)

Write-Host "=== Maven (dependency:resolve) ===" -ForegroundColor Cyan
foreach ($rel in $mvnDirs) {
    $d = Join-Path $root $rel
    if (-not (Test-Path (Join-Path $d 'pom.xml'))) {
        Write-Host "SKIP: $rel" -ForegroundColor DarkGray
        continue
    }
    Write-Host $d
    Push-Location $d
    try {
        mvn -q -DskipTests dependency:resolve
        if ($LASTEXITCODE -ne 0) { Write-Host "FAILED: $d" -ForegroundColor Red }
    }
    finally { Pop-Location }
}

Write-Host "`n=== Gradle (gradlew.bat dependencies) ===" -ForegroundColor Cyan
$gradles = Get-ChildItem -Path $root -Recurse -Filter 'gradlew.bat' -File -ErrorAction SilentlyContinue |
    Where-Object {
        $_.FullName -notmatch '\\\.git\\' -and
        $_.FullName -notmatch 'ephemeral' -and
        $_.FullName -notmatch '\\build\\'
    }

foreach ($g in $gradles) {
    $dir = $g.DirectoryName
    Write-Host $dir
    Push-Location $dir
    try {
        & .\gradlew.bat --no-daemon dependencies 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            & .\gradlew.bat --no-daemon compileJava 2>&1 | Out-Null
        }
        if ($LASTEXITCODE -ne 0) { Write-Host "FAILED: $dir" -ForegroundColor Red }
    }
    finally { Pop-Location }
}

Write-Host "`nDone. Maven cache: ~/.m2/repository ; Gradle: ~/.gradle/caches" -ForegroundColor Green
