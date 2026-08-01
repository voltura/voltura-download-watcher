[CmdletBinding()]
param(
    [string]$Version
)

& (Join-Path $PSScriptRoot "release-full.ps1") -Version $Version
exit $LASTEXITCODE
