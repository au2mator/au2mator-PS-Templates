#########
# au2mator PS Services
# Type: PowerShell Question
#
# Title: <QUESTION TITLE>
#
# v 2.0 Question Template V 2.0 (au2mator Hook, a2m_ variables, KeyVault/Stored/Other authentication)
#
# URL: https://click.au2mator.com/QuestionPS/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=PS1
# Github: https://github.com/au2mator/au2mator-PS-Templates
#
# PreReq: au2mator 5.0.8 or higher (au2mator Hook)
#
# Return a list of objects with the properties id and displayName for a dropdown question,
# or a plain text which is shown to the user if something goes wrong.
# Answers of earlier questions in the form are available as $jsondata.c_<QuestionName>.
#
# au2mator is happy to support you with Automation!
# Contact us here: https://au2mator.com/premier-services/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=PS1
#################
#region  InputParamaters
param ($au2matorhook)
$jsondata = $au2matorhook | ConvertFrom-Json
#endregion  InputParamaters

#region BasicVariables
#region BasicVariables_LogSettings
[string]$a2m_LogPath = "C:\_SCOworkingDir\TFS\PS-Services\<ServiceName>\LOGS"
[string]$a2m_LogfileName = "<QuestionName>"
[string]$a2m_LogLocation = "Local"
[string]$a2m_LogLevel = "DEBUG"
[int]$a2m_LogDeleteAfterDays = 30
#endregion BasicVariables_LogSettings

[string]$a2m_FallbackLanguage = "EN"

[string]$a2m_Authentication = "KeyVault"
if ($a2m_Authentication -eq "KeyVault") {
    $global:a2m_AZKeyVaultResponse = $null
    [string]$a2m_AZKeyVaultName = "AA-Prod-au2matorInternal"
    [string]$a2m_AZKeyVaultEnvironment = "Hybrid"
    [string]$a2m_AZKeyVaultEnvironmentHybrid = "AzureVM"
}
#endregion BasicVariables


#region Functions
function Write-au2matorLog {
    [CmdletBinding()]
    param (
        [ValidateSet('DEBUG', 'INFO', 'WARNING', 'ERROR')]
        [string]$Type,
        [string]$Text
    )
    if ($a2m_LogLevel -eq "DEBUG" -and ($Type -eq "DEBUG" -or $Type -eq "INFO" -or $Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "INFO" -and ($Type -eq "INFO" -or $Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "WARNING" -and ($Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "ERROR" -and $Type -eq "ERROR") { $Logging = $true }
    else { $Logging = $false }

    if ($Logging) {
        if ($a2m_LogLocation -eq "Local" -or $a2m_LogLocation -eq "Hybrid") {
            if (!(Test-Path -Path $a2m_LogPath)) { try { $null = New-Item -Path $a2m_LogPath -ItemType Directory } catch { } }
            [string]$logFile = '{0}\{1}_{2}.log' -f $a2m_LogPath, $(Get-Date -Format 'yyyyMMdd'), $a2m_LogfileName
            Out-File -FilePath $logFile -Append -InputObject ('{0}: <{1}> {2}' -f $(Get-Date -Format dd.MM.yyyy-HH:mm:ss), $Type, $Text) -Encoding utf8
        }
        if ($a2m_LogLocation -eq "Hybrid" -or $a2m_LogLocation -eq "Azure") {
            $logEntry = '{0}: <{1}> {2}' -f $(Get-Date -Format yyyyMMdd_HHmmss), $Type, $Text
            switch ($Type) {
                INFO { Write-Verbose $logEntry }; WARNING { Write-Warning $logEntry }
                ERROR { Write-Error $logEntry }; DEBUG { Write-Verbose $logEntry }
                Default { Write-Verbose $logEntry }
            }
        }
    }
}

function Get-AZKeyVaultSecret {
    param ([string]$SecretName)
    $ResourceURL = "https://vault.azure.net/&api-version=2021-02-01"
    if ($null -eq $global:a2m_AZKeyVaultResponse) {
        if ($a2m_AZKeyVaultEnvironment -eq "Hybrid") {
            if ($a2m_AZKeyVaultEnvironmentHybrid -eq "AzureArc") {
                $endpoint = "http://localhost:40342/metadata/identity/oauth2/token?resource=$ResourceURL"
                try { Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True' } -UseBasicParsing }
                catch { $wwwAuthHeader = $_.Exception.Response.Headers["WWW-Authenticate"] }
                if ($wwwAuthHeader -match "Basic realm=.+") { $secretFile = ($wwwAuthHeader -split "Basic realm=")[1] }
                $secret = cat -Raw $secretFile
                $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True'; Authorization = "Basic $secret" } -UseBasicParsing).RawContentStream.ToArray()) | ConvertFrom-Json
            }
            elseif ($a2m_AZKeyVaultEnvironmentHybrid -eq "AzureVM") {
                $endpoint = "http://169.254.169.254/metadata/identity/oauth2/token?resource=$ResourceURL"
                $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True' } -UseBasicParsing).RawContentStream.ToArray()) | ConvertFrom-Json
            }
        }
        else {
            $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -UseBasicParsing -Uri "$($env:IDENTITY_ENDPOINT)?resource=$resourceURL" -Method 'GET' -Headers @{'X-IDENTITY-HEADER' = "$env:IDENTITY_HEADER"; 'Metadata' = 'True' }).RawContentStream.ToArray()) | ConvertFrom-Json
        }
    }
    $token = $global:a2m_AZKeyVaultResponse.access_token
    $Return = Invoke-RestMethod -Uri "https://$($a2m_AZKeyVaultName).vault.azure.net/secrets/$($SecretName)?api-version=7.4" -Method GET -Headers @{Authorization = "Bearer $($token)" }
    return $return.value
}

function Get-AzureResourcePaging {
    param ($URL, $AuthHeader)
    $Response = Invoke-RestMethod -Method GET -Uri $URL -Headers $AuthHeader
    $Resources = $Response.value
    $ResponseNextLink = $Response."@odata.nextLink"
    while ($null -ne $ResponseNextLink) {
        $Response = Invoke-RestMethod -Uri $ResponseNextLink -Headers $AuthHeader -Method Get
        $ResponseNextLink = $Response."@odata.nextLink"
        $Resources += $Response.value
    }
    return $Resources
}


Function Get-EndUserText {
    [CmdletBinding()]
    Param(
        [ValidateSet('EN', 'DE')]
        [string]$Language,
        [ValidateSet('NoDataFound', 'ErrorAuth', 'ErrorGetData')]   # add your own keys here
        [string]$Key,
        [hashtable]$Placeholders
    )
    Write-au2matorLog -Type DEBUG -Text "Function Get-EndUserText"

    $Phrases_DE = @{
        "NoDataFound"  = "Es wurden keine Daten gefunden. Bitte kontaktieren Sie den Helpdesk."
        "ErrorAuth"    = "Fehler bei der Authentifizierung. Bitte kontaktieren Sie den Helpdesk."
        "ErrorGetData" = "Fehler beim Abrufen der Daten. Bitte kontaktieren Sie den Helpdesk."
    }
    $Phrases_EN = @{
        "NoDataFound"  = "No data found. Please contact the helpdesk."
        "ErrorAuth"    = "Authentication error. Please contact the helpdesk."
        "ErrorGetData" = "Error retrieving data. Please contact the helpdesk."
    }

    $MailPhrases = Get-Variable "Phrases_$($Language)" -ValueOnly -ErrorAction SilentlyContinue
    if (-not $MailPhrases) { $MailPhrases = $Phrases_EN }
    $f_Text = $MailPhrases[$Key]
    if ($Placeholders) {
        foreach ($placeholder in $Placeholders.GetEnumerator()) {
            $f_Text = $f_Text.replace("{$($placeholder.Key)}", [string]$placeholder.Value)
        }
    }
    return $f_Text
}
#endregion Functions


#region CustomVariables
# Secrets for the data source (Microsoft Graph in this example), loaded from KeyVault - adapt to Stored / Other like in the service template
$Graph_tenantID = Get-AZKeyVaultSecret -SecretName "MSGraphAPI-tenantID"
$Graph_clientId = Get-AZKeyVaultSecret -SecretName "MSGraphAPI-clientID"
$Graph_clientSecret = Get-AZKeyVaultSecret -SecretName "MSGraphAPI-Secret"
$MSGRAPHAPI_BaseURL = "https://graph.microsoft.com/v1.0"
#endregion CustomVariables


#region Script
Write-au2matorLog -Type INFO -Text "Start Script"

# Determine language upfront
if ($jsondata.Internal.Language.length -gt 0) { $f_Language = $jsondata.Internal.Language.ToUpper() }
else { $f_Language = $a2m_FallbackLanguage.ToUpper() }

try {
    Write-au2matorLog -Type INFO -Text "TRY to authenticate with MS GRAPH API"
    $token_Body = @{
        Grant_Type    = "client_credentials"
        Scope         = "https://graph.microsoft.com/.default"
        Client_Id     = $Graph_clientId
        Client_Secret = $Graph_clientSecret
    }
    $token_Response = Invoke-RestMethod -Uri "https://login.microsoftonline.com/$Graph_tenantID/oauth2/v2.0/token" -Method POST -Body $token_Body
    $token_Header = @{
        "Authorization" = "Bearer $($token_Response.access_token)"
        "Content-type"  = "application/json"
    }

    try {
        Write-au2matorLog -Type INFO -Text "TRY to get the data"
        # Example: all enabled users. Replace with your own query
        $Items = Get-AzureResourcePaging -URL "$MSGRAPHAPI_BaseURL/users?`$select=id,displayName,userPrincipalName&`$filter=accountEnabled eq true" -AuthHeader $token_Header

        if (-not $Items -or $Items.Count -eq 0) {
            Write-au2matorLog -Type WARNING -Text "No data found"
            $Return = Get-EndUserText -Language $f_Language -Key "NoDataFound"
        }
        else {
            # id = value that is passed to the service, displayName = text shown in the dropdown
            $Return = $Items | Sort-Object displayName | ForEach-Object {
                [PSCustomObject]@{
                    id          = $_.userPrincipalName
                    displayName = "$($_.displayName) ($($_.userPrincipalName))"
                }
            }
        }
    }
    catch {
        Write-au2matorLog -Type ERROR -Text "Error getting data: $($_.Exception.Message)"
        $Return = Get-EndUserText -Language $f_Language -Key "ErrorGetData"
    }
}
catch {
    Write-au2matorLog -Type ERROR -Text "Failed to authenticate: $($_.Exception.Message)"
    $Return = Get-EndUserText -Language $f_Language -Key "ErrorAuth"
}

#endregion Script

return $Return