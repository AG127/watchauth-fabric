<#
.SYNOPSIS
  Runs a fabric-samples shell script using Git Bash (same behavior as macOS/Linux).

.DESCRIPTION
  Hyperledger Fabric sample scripts are written for bash. On Windows, install
  Git for Windows (includes bash.exe) or use WSL. This script locates bash.exe
  and runs the target .sh with the correct working directory.

.PARAMETER RelativePath
  Path to the .sh file relative to the fabric-samples repo root, e.g. "test-network/network.sh"

.EXAMPLE
  .\Invoke-BashScript.ps1 test-network/network.sh up
  .\Invoke-BashScript.ps1 test-network/network.sh down
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $RelativePath,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $ScriptArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-GitBash {
    $candidates = @(
        (Join-Path $env:ProgramFiles 'Git\bin\bash.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Git\bin\bash.exe'),
        (Join-Path $env:LocalAppData 'Programs\Git\bin\bash.exe')
    )
    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { return $c }
    }
    $cmd = Get-Command bash.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

$bash = Get-GitBash
if (-not $bash) {
    Write-Error @"
bash.exe not found. Install Git for Windows (includes Git Bash):
  https://git-scm.com/download/win

Alternatively, open 'Git Bash' and run your script from the repo root, or use WSL.
"@
    exit 1
}

# fabric-samples/scripts/windows -> repo root is two levels up (PowerShell 5: Join-Path is 2-arg only)
$repoRoot = Resolve-Path (Join-Path (Join-Path $PSScriptRoot '..') '..')
$scriptFull = Join-Path $repoRoot $RelativePath
if (-not (Test-Path -LiteralPath $scriptFull)) {
    Write-Error "Script not found: $scriptFull"
    exit 1
}

$scriptDir = Split-Path -Parent $scriptFull
$scriptName = Split-Path -Leaf $scriptFull

# Git Bash path for cd (e.g. C:\foo -> /c/foo)
# Use forward slashes to avoid MSYS argument mangling.
$winDirForBash = ($scriptDir -replace '\\', '/')
$unixDir = & $bash -lc "cygpath -u ""$winDirForBash"""
if ($LASTEXITCODE -ne 0) {
    Write-Error "cygpath failed. Is this Git for Windows bash?"
    exit 1
}

# Git Bash treats '\' as escape in paths (e.g. ..\foo becomes ..foo). Normalize to / for POSIX.
# Arguments are passed through `bash -lc "<one string>"`; characters like ( ) ' must be shell-safe.
function ConvertTo-BashSingleQuotedLiteral {
    param([string] $Value)
    $q = [char]39
    $repl = '{0}\{0}{0}' -f $q
    $escaped = $Value.Replace("$q", $repl)
    return $q + $escaped + $q
}

$normalizedArgs = @(
    if ($null -ne $ScriptArgs) {
        foreach ($a in $ScriptArgs) {
            if ($null -eq $a) { continue }
            $s = [string]$a
            if ($s -match '\\') { $s = $s -replace '\\', '/' }
            ConvertTo-BashSingleQuotedLiteral $s
        }
    }
)
$argLine = $normalizedArgs -join ' '
$command = "set -euo pipefail; cd '$unixDir' && exec ./$scriptName"
if ($argLine) {
    $command += " $argLine"
}

Write-Host "Using bash: $bash" -ForegroundColor DarkGray
Write-Host "cd $unixDir && ./$scriptName $($ScriptArgs -join ' ')" -ForegroundColor DarkGray

& $bash -lc $command
exit $LASTEXITCODE
