<#
.SYNOPSIS
  Windows-friendly entry point for test-network/network.sh (requires Git Bash).

.EXAMPLE
  .\network.ps1 up
  .\network.ps1 up createChannel -c mychannel -ca
  .\network.ps1 down
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $RemainingArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$invoke = Join-Path $PSScriptRoot '..\scripts\windows\Invoke-BashScript.ps1'
if (-not (Test-Path -LiteralPath $invoke)) {
    Write-Error "Missing $invoke - run from a full fabric-samples clone."
    exit 1
}

& $invoke -RelativePath 'test-network/network.sh' @RemainingArgs
exit $LASTEXITCODE
