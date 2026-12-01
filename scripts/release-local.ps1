[CmdletBinding()]
param(
    [string]$Version,
    [string]$SigningConfig
)

& (Join-Path $PSScriptRoot "release-full.ps1") -Version $Version -SigningConfig $SigningConfig
exit $LASTEXITCODE
