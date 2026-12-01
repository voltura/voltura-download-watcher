[CmdletBinding()]
param(
    [string]$Version,
    [string]$Runtime = "win-x64",
    [switch]$SkipBuild,
    [string]$SigningConfig,
    [switch]$Unsigned
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$runtimeInvariant = "win-x64"
if ($Runtime -cne $runtimeInvariant) {
    throw "Runtime '$Runtime' is not supported. Voltura Download Watcher installers require $runtimeInvariant."
}

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$projectPath = Join-Path $repoRoot "VolturaDownloadWatcher\VolturaDownloadWatcher.csproj"
$projectXml = [xml][System.IO.File]::ReadAllText($projectPath)
if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = [string]$projectXml.Project.PropertyGroup.Version
}

$semVerPattern = '^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$'
if ([string]::IsNullOrWhiteSpace($Version) -or $Version -notmatch $semVerPattern) {
    throw "Version '$Version' is not a supported semantic version."
}

$versionCore = ($Version -split '[+-]', 2)[0]
foreach ($part in @($versionCore -split '\.')) {
    if ([int64]$part -gt 65535) {
        throw "Each numeric version part must be between 0 and 65535."
    }
}
$versionQuad = "$versionCore.0"

if ($Unsigned -and $SigningConfig) {
    throw "-Unsigned cannot be combined with -SigningConfig."
}
$signing = if (-not $Unsigned) {
    Import-Module (Join-Path $PSScriptRoot "CodeSigning.psm1")
    Get-VolturaSigningConfiguration -Path $SigningConfig
}

$publishRoot = [System.IO.Path]::GetFullPath((Join-Path $repoRoot "artifacts\publish"))
$fullPublishDir = Join-Path $publishRoot "VolturaDownloadWatcher-$Runtime-full"
$smallPublishDir = Join-Path $publishRoot "VolturaDownloadWatcher-$Runtime-framework-dependent"
$fullInstallerPath = Join-Path $publishRoot "VolturaDownloadWatcher-Setup-$Version-$Runtime-full.exe"
$smallInstallerPath = Join-Path $publishRoot "VolturaDownloadWatcher-Setup-$Version-$Runtime.exe"
$installerScript = Join-Path $repoRoot "installer\VolturaDownloadWatcher.nsi"

[System.IO.Directory]::CreateDirectory($publishRoot) | Out-Null

if (-not $publishRoot.StartsWith($repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Publish root escaped the project directory: $publishRoot"
}

& (Join-Path $PSScriptRoot "generate-icon.ps1")
& (Join-Path $PSScriptRoot "generate-installer-images.ps1")

if (-not $SkipBuild) {
    foreach ($directory in @($fullPublishDir, $smallPublishDir)) {
        if (Test-Path -LiteralPath $directory) {
            Remove-Item -LiteralPath $directory -Recurse -Force
        }
    }

    & dotnet publish $projectPath `
        -c Release `
        -r $Runtime `
        --self-contained true `
        -p:PublishSingleFile=true `
        -p:IncludeNativeLibrariesForSelfExtract=true `
        -p:DebugType=None `
        -p:DebugSymbols=false `
        -o $fullPublishDir
    if ($LASTEXITCODE -ne 0) {
        throw "Self-contained dotnet publish failed with exit code $LASTEXITCODE."
    }

    & dotnet publish $projectPath `
        -c Release `
        -r $Runtime `
        --self-contained false `
        -p:PublishSingleFile=false `
        -p:DebugType=None `
        -p:DebugSymbols=false `
        -o $smallPublishDir
    if ($LASTEXITCODE -ne 0) {
        throw "Framework-dependent dotnet publish failed with exit code $LASTEXITCODE."
    }
}

foreach ($directory in @($fullPublishDir, $smallPublishDir)) {
    $publishedExecutable = Join-Path $directory "Voltura Download Watcher.exe"
    if (-not (Test-Path -LiteralPath $publishedExecutable -PathType Leaf)) {
        throw "Expected published executable was not found: $publishedExecutable"
    }
    if ($signing) {
        Set-VolturaExecutableSignature -Path $publishedExecutable -Signing $signing
    }
    elseif ((Get-AuthenticodeSignature -LiteralPath $publishedExecutable).Status -ne 'NotSigned') {
        throw "Unsigned packaging needs a fresh unsigned application build. Rerun without -SkipBuild."
    }
}

$makensis = Get-Command makensis -ErrorAction SilentlyContinue
$makensisPath = if ($null -ne $makensis) { $makensis.Source } else { $null }
if ([string]::IsNullOrWhiteSpace($makensisPath)) {
    $makensisPath = @(
        "${env:ProgramFiles(x86)}\NSIS\makensis.exe",
        "$env:ProgramFiles\NSIS\makensis.exe"
    ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if ([string]::IsNullOrWhiteSpace($makensisPath)) {
    throw "makensis was not found. Install NSIS 3.12 or later and rerun this script."
}

function Invoke-InstallerBuild {
    param(
        [Parameter(Mandatory = $true)][string]$PublishDirectory,
        [Parameter(Mandatory = $true)][string]$OutputPath,
        [switch]$FrameworkDependent
    )

    $resolvedPublishDirectory = [System.IO.Path]::GetFullPath($PublishDirectory)
    if (-not $resolvedPublishDirectory.StartsWith($publishRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Publish directory escaped the publish root: $resolvedPublishDirectory"
    }
    $installedBytes = (Get-ChildItem -LiteralPath $PublishDirectory -Recurse -File | Measure-Object Length -Sum).Sum
    $installedSizeKb = [int][math]::Ceiling($installedBytes / 1KB)
    $arguments = @(
        "/WX",
        "/DAPP_VERSION=$Version",
        "/DAPP_VERSION_QUAD=$versionQuad",
        "/DAPP_ESTIMATED_SIZE_KB=$installedSizeKb",
        "/DPUBLISH_DIR=$PublishDirectory",
        "/DOUTPUT_FILE=$OutputPath"
    )
    if ($FrameworkDependent) {
        $arguments += "/DFRAMEWORK_DEPENDENT"
    }
    $arguments += $installerScript

    & $makensisPath @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "makensis failed with exit code $LASTEXITCODE."
    }
    if (-not (Test-Path -LiteralPath $OutputPath -PathType Leaf)) {
        throw "Expected installer was not created: $OutputPath"
    }
}

$stagingDirectory = Join-Path $publishRoot ('.installer-build-' + [guid]::NewGuid().ToString('N'))
[System.IO.Directory]::CreateDirectory($stagingDirectory) | Out-Null
$stagedFull = Join-Path $stagingDirectory (Split-Path -Leaf $fullInstallerPath)
$stagedSmall = Join-Path $stagingDirectory (Split-Path -Leaf $smallInstallerPath)
try {
    Invoke-InstallerBuild -PublishDirectory $fullPublishDir -OutputPath $stagedFull
    Invoke-InstallerBuild -PublishDirectory $smallPublishDir -OutputPath $stagedSmall -FrameworkDependent

    if ($signing) {
        Set-VolturaExecutableSignature -Path $stagedFull -Signing $signing
        Set-VolturaExecutableSignature -Path $stagedSmall -Signing $signing
    }

    Move-Item -LiteralPath $stagedFull -Destination $fullInstallerPath -Force
    Move-Item -LiteralPath $stagedSmall -Destination $smallInstallerPath -Force
}
finally {
    foreach ($stagedInstaller in @($stagedFull, $stagedSmall)) {
        if (Test-Path -LiteralPath $stagedInstaller) {
            Remove-Item -LiteralPath $stagedInstaller -Force
        }
    }
    [System.IO.Directory]::Delete($stagingDirectory)
}

Write-Host "Created full installer: $fullInstallerPath"
Write-Host "Created small installer: $smallInstallerPath"
