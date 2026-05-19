<#
.SYNOPSIS
  Install Apache Maven and Gradle for the current Windows user (ZIP download, no winget package required).

.DESCRIPTION
  Downloads official binaries into %LOCALAPPDATA%\JavaTools and prepends bin folders to your USER Path.
  Re-open the terminal (or sign out/in) after running so PATH updates apply.

  Requires: PowerShell 5.1+, JDK on PATH (for mvn/gradle to run builds).

.PARAMETER MavenVersion
.PARAMETER GradleVersion
#>
param(
    [string] $MavenVersion = '3.9.9',
    [string] $GradleVersion = '8.10.2'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Add-UserPathEntry {
    param([string] $Directory)
    if (-not (Test-Path -LiteralPath $Directory)) { return }
    $key = 'Environment'
    $name = 'Path'
    $userPath = [Environment]::GetEnvironmentVariable($name, 'User')
    if ([string]::IsNullOrEmpty($userPath)) { $userPath = '' }
    $parts = $userPath -split ';' | Where-Object { $_ -and $_.Trim() -ne '' }
    $norm = (Resolve-Path $Directory).Path.TrimEnd('\')
    if ($parts -contains $norm) {
        Write-Host "PATH already contains: $norm" -ForegroundColor DarkGray
        return
    }
    $newPath = "$norm;$userPath".TrimEnd(';')
    [Environment]::SetEnvironmentVariable($name, $newPath, 'User')
    $env:Path = "$norm;$env:Path"
    Write-Host "Added to user PATH: $norm" -ForegroundColor Green
}

function Expand-Zip {
    param([string] $ZipPath, [string] $Destination)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $Destination)
}

$base = Join-Path $env:LOCALAPPDATA 'JavaTools'
New-Item -ItemType Directory -Path $base -Force | Out-Null
$temp = Join-Path $env:TEMP 'fabric-samples-tool-install'
New-Item -ItemType Directory -Path $temp -Force | Out-Null

# --- Maven ---
$mavenName = "apache-maven-$MavenVersion"
$mavenHome = Join-Path $base $mavenName
$mavenBin = Join-Path $mavenHome 'bin'
$mvnExe = Join-Path $mavenBin 'mvn.cmd'

if (Get-Command mvn -ErrorAction SilentlyContinue) {
    Write-Host "Maven already on PATH: $((Get-Command mvn).Source)" -ForegroundColor Cyan
}
elseif (Test-Path -LiteralPath $mvnExe) {
    Write-Host "Maven already installed at $mavenHome" -ForegroundColor Cyan
    Add-UserPathEntry $mavenBin
    [Environment]::SetEnvironmentVariable('MAVEN_HOME', $mavenHome, 'User')
}
else {
    $mavenZip = Join-Path $temp "$mavenName-bin.zip"
    $mavenUrl = "https://dlcdn.apache.org/maven/maven-3/$MavenVersion/binaries/$mavenName-bin.zip"
    Write-Host "Downloading Maven $MavenVersion ..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $mavenUrl -OutFile $mavenZip -UseBasicParsing
    Expand-Zip -ZipPath $mavenZip -Destination $base
    Remove-Item $mavenZip -Force
    Add-UserPathEntry $mavenBin
    [Environment]::SetEnvironmentVariable('MAVEN_HOME', $mavenHome, 'User')
    Write-Host "Maven installed: $mavenHome" -ForegroundColor Green
}

# --- Gradle ---
$gradleName = "gradle-$GradleVersion"
$gradleHome = Join-Path $base $gradleName
$gradleBin = Join-Path $gradleHome 'bin'
$gradleBat = Join-Path $gradleBin 'gradle.bat'

if (Get-Command gradle -ErrorAction SilentlyContinue) {
    Write-Host "Gradle already on PATH: $((Get-Command gradle).Source)" -ForegroundColor Cyan
}
elseif (Test-Path -LiteralPath $gradleBat) {
    Write-Host "Gradle already installed at $gradleHome" -ForegroundColor Cyan
    Add-UserPathEntry $gradleBin
    [Environment]::SetEnvironmentVariable('GRADLE_HOME', $gradleHome, 'User')
}
else {
    $gradleZip = Join-Path $temp "$gradleName-bin.zip"
    $gradleUrl = "https://services.gradle.org/distributions/$gradleName-bin.zip"
    Write-Host "Downloading Gradle $GradleVersion ..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $gradleUrl -OutFile $gradleZip -UseBasicParsing
    Expand-Zip -ZipPath $gradleZip -Destination $base
    Remove-Item $gradleZip -Force
    Add-UserPathEntry $gradleBin
    [Environment]::SetEnvironmentVariable('GRADLE_HOME', $gradleHome, 'User')
    Write-Host "Gradle installed: $gradleHome" -ForegroundColor Green
}

Write-Host "`nVerifying (this session PATH):" -ForegroundColor Cyan
& mvn -version
& gradle -version

Write-Host "`nDone. If 'mvn' or 'gradle' is not found in a NEW terminal, sign out once or reboot." -ForegroundColor Yellow
Write-Host "Install location: $base" -ForegroundColor DarkGray
