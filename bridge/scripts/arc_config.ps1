# arc_config.ps1 - Get/Set-ArcConfig, the trusted ARC sealers of the organization.
#
# Same parameters as exo_object.ps1. -Identity is Default for Set-ArcConfig;
# Get-ArcConfig has no -Identity. The configuration
# always exists: it is never created or removed. Set-ArcConfig refuses an empty
# list, a single space empties it. The sealers are read as one value or as a
# list depending on the tenant: both are returned as a list of domains.

param(
    [string]$TenantId              = "",
    [string]$ClientId              = "",
    [string]$CertificateThumbprint = "",
    [string]$CertificatePath       = "",
    [string]$CertificatePassword   = "",
    [string]$Environment           = "global",

    [Parameter(Mandatory)] [ValidateSet("Get","Create","Update","Delete")] [string]$Action,

    [Parameter(Mandatory)] [ValidateSet("ArcConfig")] [string]$Noun,
    [Parameter(Mandatory)] [string]$Identity,
    [string]$Values     = "",
    [string]$Properties = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot/auth.ps1" -TenantId $TenantId -ClientId $ClientId -CertificatePath $CertificatePath -CertificatePassword $CertificatePassword -CertificateThumbprint $CertificateThumbprint -Environment $Environment
. "$PSScriptRoot/common.ps1"

$splat = ConvertFrom-BridgeValues $Values

function Read-BridgeArc {
    $config = Invoke-BridgeRetry { @(Get-ArcConfig) | Select-Object -First 1 }
    if ($null -eq $config) { throw "ArcConfig '$Identity' couldn't be found." }
    $sealers = @(Get-BridgeProp $config "ArcTrustedSealers" | Where-Object { $null -ne $_ } |
        ForEach-Object { $_.ToString() -split ',' } |
        ForEach-Object { $_.Trim() } | Where-Object { $_ })
    ConvertTo-Json -Compress -Depth 4 -InputObject ([ordered]@{
        Name              = "default"
        ArcTrustedSealers = [string[]]$sealers
    })
}

try {
    switch ($Action) {
        "Get" {
            try { Read-BridgeArc } catch {
                if (Test-BridgeNotFound $_.Exception.Message) { exit 0 }
                throw
            }
        }
        { $_ -in "Create", "Update" } {
            if ($splat.ContainsKey("ArcTrustedSealers")) {
                $sealers = if ($null -eq $splat["ArcTrustedSealers"]) { " " } else { [string[]]$splat["ArcTrustedSealers"] }
                Invoke-BridgeRetry { Set-ArcConfig -Identity $Identity -ArcTrustedSealers $sealers | Out-Null }
            }
            Read-BridgeArc
        }
        "Delete" { "{}" }
    }
} catch {
    [Console]::Error.WriteLine("$Noun $Action failed: $($_.Exception.Message)")
    exit 1
}
