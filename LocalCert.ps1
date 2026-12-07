#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Creates the Entra ID client certificate for the au2mator Portal on the web server.

.DESCRIPTION
    Set the values in the "Settings" region below, then run the script as administrator.
    1. Creates a self-signed RSA 2048 / SHA256 certificate in LocalMachine\My (non-exportable private key, CNG).
    2. Grants the IIS app pool identity read access to the private key.
    3. Exports the public part (.cer) for the upload to the Entra ID app registration.
    4. Prints the values for the EntraId section of appsettings.json (the file is NOT changed).

    The portal reads the certificate from LocalMachine\My by its thumbprint.
#>
[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = "Stop"

#region Settings
$Subject       = "CN=au2mator Portal Entra ID"   # certificate subject
$ValidityYears = 2                               # validity in years
$AppPoolName   = "au2mator"                      # IIS app pool of the au2mator Portal
$ExportPath    = "C:\_au2mator\Cert"             # target folder for the public key (.cer)
#endregion Settings

$notAfter = (Get-Date).AddYears($ValidityYears)

if ($PSCmdlet.ShouldProcess("LocalMachine\My", "Create certificate '$Subject' valid until $($notAfter.ToString('yyyy-MM-dd'))")) {

    #region 1. Certificate
    $cert = New-SelfSignedCertificate -Subject $Subject `
        -CertStoreLocation "Cert:\LocalMachine\My" `
        -KeyAlgorithm RSA -KeyLength 2048 -HashAlgorithm SHA256 `
        -KeyUsage DigitalSignature -KeyExportPolicy NonExportable `
        -Provider "Microsoft Software Key Storage Provider" `
        -NotAfter $notAfter
    Write-Host "Certificate created: $($cert.Thumbprint)  (valid until $($cert.NotAfter.ToString('yyyy-MM-dd')))"
    #endregion

    #region 2. Private key access for the app pool
    $rsa = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($cert)
    $keyName = $rsa.Key.UniqueName
    $keyFile = Get-ChildItem "$env:ProgramData\Microsoft\Crypto\Keys", "$env:ProgramData\Microsoft\Crypto\RSA\MachineKeys" `
        -Filter $keyName -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $keyFile) { throw "Private key file '$keyName' not found." }

    $identity = "IIS APPPOOL\$AppPoolName"
    $acl = Get-Acl $keyFile.FullName
    $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($identity, "Read", "Allow")))
    Set-Acl -Path $keyFile.FullName -AclObject $acl
    Write-Host "Read access on the private key granted to $identity"
    #endregion

    #region 3. Export public key
    if (-not (Test-Path $ExportPath)) { $null = New-Item -ItemType Directory -Path $ExportPath }
    $cerFile = Join-Path $ExportPath "au2mator-portal-$($cert.Thumbprint).cer"
    $null = Export-Certificate -Cert $cert -FilePath $cerFile -Type CERT
    Write-Host "Public key exported: $cerFile"
    #endregion

    #region 4. Output
    Write-Host ""
    Write-Host "1) Upload the .cer to the app registration (Certificates & secrets > Certificates)"
    Write-Host '2) appsettings.json, section "EntraId":'
    Write-Host '     "CredentialType": "Certificate",'
    Write-Host "     `"CertificateThumbprint`": `"$($cert.Thumbprint)`""
    Write-Host "   (ClientSecret is not used with Certificate)"
    Write-Host "3) Restart-WebAppPool -Name $AppPoolName"
    Write-Host "Renew before $($cert.NotAfter.AddDays(-30).ToString('yyyy-MM-dd')): create the new certificate, add its .cer to the app registration, switch the thumbprint, then remove the old one."
    [pscustomobject]@{ Thumbprint = $cert.Thumbprint; NotAfter = $cert.NotAfter; CerFile = $cerFile; PrivateKeyFile = $keyFile.FullName }
    #endregion
}
