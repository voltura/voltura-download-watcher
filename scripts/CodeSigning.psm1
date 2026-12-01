Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-VolturaSigningConfiguration {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = Join-Path $env:LOCALAPPDATA 'Voltura\Markdown\Signing\signing.json'
    }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Signing configuration was not found at '$Path'. Set up signing in Voltura Markdown or pass -SigningConfig."
    }

    $settings = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    $thumbprint = $settings.certificateThumbprint
    $timestamp = [uri]$settings.timestampUrl
    $allowSelfSigned = $settings.PSObject.Properties['allowSelfSigned']
    if ($thumbprint -notmatch '^[A-Fa-f0-9]{40}$') {
        throw 'Signing requires a valid code-signing certificate thumbprint.'
    }
    if (-not $timestamp -or -not $timestamp.IsAbsoluteUri -or $timestamp.Scheme -notin @('http', 'https') -or -not $timestamp.Host -or $timestamp.UserInfo) {
        throw 'Provide an HTTP(S) RFC 3161 timestamp URL without credentials.'
    }

    $certificate = Get-Item -LiteralPath "Cert:\CurrentUser\My\$thumbprint"
    $now = Get-Date
    $codeSigning = @($certificate.EnhancedKeyUsageList | Where-Object { $_.ObjectId -eq '1.3.6.1.5.5.7.3.3' })
    if (-not $certificate.HasPrivateKey -or $codeSigning.Count -eq 0 -or $certificate.NotBefore -gt $now -or $certificate.NotAfter -le $now) {
        throw 'The selected CurrentUser certificate needs a private key, Code Signing usage, and valid dates.'
    }
    $selfSignedAllowed = $null -ne $allowSelfSigned -and $allowSelfSigned.Value -is [bool] -and $allowSelfSigned.Value
    if ($certificate.Subject -ceq $certificate.Issuer -and -not $selfSignedAllowed) {
        throw 'A self-signed signing certificate requires allowSelfSigned to be true in the signing configuration.'
    }

    $signTool = (Get-Command signtool.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1)
    if (-not $signTool) {
        $sdk = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
        $signTool = Get-ChildItem -LiteralPath $sdk -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^\d+\.\d+\.\d+\.\d+$' } |
            Sort-Object { [version]$_.Name } -Descending |
            ForEach-Object { Join-Path $_.FullName 'x64\signtool.exe' } |
            Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
            Select-Object -First 1
    }
    if (-not $signTool) {
        throw 'Install the Windows SDK signing tools or put signtool.exe on PATH.'
    }

    [pscustomobject]@{
        Thumbprint = $thumbprint
        TimestampUrl = $timestamp.AbsoluteUri
        AllowSelfSigned = $selfSignedAllowed
        SignTool = $signTool
    }
}

function Assert-VolturaExecutableSignature {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)]$Signing
    )

    $file = (Resolve-Path -LiteralPath $Path).ProviderPath
    $signature = Get-AuthenticodeSignature -LiteralPath $file
    if ($signature.SignatureType -ne 'Authenticode' -or -not $signature.SignerCertificate -or $signature.SignerCertificate.Thumbprint -ine $Signing.Thumbprint) {
        throw "Executable is not signed by the selected certificate: $file"
    }
    if (-not $signature.TimeStamperCertificate) {
        throw "Executable needs an Authenticode timestamp: $file"
    }
    $selfSigned = $signature.SignerCertificate.Subject -ceq $signature.SignerCertificate.Issuer
    if ($selfSigned -and -not $Signing.AllowSelfSigned) {
        throw "A self-signed signature requires allowSelfSigned to be true: $file"
    }

    # Match Markdown's trust check, including the native reason for an untrusted signature.
    if (-not ('VolturaDownloadWatcherSigning.Trust' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace VolturaDownloadWatcherSigning
{
    public static class Trust
    {
        [StructLayout(LayoutKind.Sequential)]
        struct FileInfo
        {
            public uint Size;
            public IntPtr Path, Handle, KnownSubject;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct TrustData
        {
            public uint Size;
            public IntPtr Policy, Sip;
            public uint Ui, Revocation, Union;
            public IntPtr File;
            public uint StateAction;
            public IntPtr State, Url;
            public uint Flags, Context;
            public IntPtr SignatureSettings;
        }

        [DllImport("wintrust.dll", ExactSpelling = true)]
        static extern uint WinVerifyTrust(IntPtr window, ref Guid action, ref TrustData data);

        public static uint Verify(string path)
        {
            var filePath = Marshal.StringToCoTaskMemUni(path);
            var fileInfo = Marshal.AllocCoTaskMem(Marshal.SizeOf(typeof(FileInfo)));
            try
            {
                var info = new FileInfo { Size = (uint)Marshal.SizeOf(typeof(FileInfo)), Path = filePath };
                Marshal.StructureToPtr(info, fileInfo, false);
                var data = new TrustData {
                    Size = (uint)Marshal.SizeOf(typeof(TrustData)),
                    Ui = 2, // WTD_UI_NONE
                    Union = 1, // WTD_CHOICE_FILE
                    File = fileInfo,
                    Flags = 0x10 // WTD_REVOCATION_CHECK_NONE
                };
                var action = new Guid("00AAC56B-CD44-11d0-8CC2-00C04FC295EE");
                return WinVerifyTrust(new IntPtr(-1), ref action, ref data);
            }
            finally
            {
                Marshal.FreeCoTaskMem(fileInfo);
                Marshal.FreeCoTaskMem(filePath);
            }
        }
    }
}
'@
    }

    $result = [VolturaDownloadWatcherSigning.Trust]::Verify($file)
    $expectedUntrustedRoot = $selfSigned -and $result -eq 0x800B0109L
    if ($result -ne 0 -and -not $expectedUntrustedRoot) {
        throw ('Authenticode verification failed (0x{0:X8}): {1}' -f $result, $file)
    }
}

function Set-VolturaExecutableSignature {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)]$Signing
    )

    $file = (Resolve-Path -LiteralPath $Path).ProviderPath
    if ([IO.Path]::GetExtension($file) -ine '.exe') {
        throw "Signing requires an executable file: $file"
    }
    if ((Get-AuthenticodeSignature -LiteralPath $file).Status -eq 'NotSigned') {
        & $Signing.SignTool sign /s My /sha1 $Signing.Thumbprint /fd SHA256 /tr $Signing.TimestampUrl /td SHA256 `
            /d 'Voltura Download Watcher' /du 'https://github.com/voltura/voltura-download-watcher' $file
        if ($LASTEXITCODE -ne 0) {
            throw "Authenticode signing or timestamping failed: $file"
        }
    }

    Assert-VolturaExecutableSignature -Path $file -Signing $Signing
    Write-Host "Verified timestamped signature: $file"
}

Export-ModuleMember -Function Get-VolturaSigningConfiguration, Assert-VolturaExecutableSignature, Set-VolturaExecutableSignature
