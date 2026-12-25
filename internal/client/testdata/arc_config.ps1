# arc_config.ps1 - runs bridge/scripts/arc_config.ps1 against fake cmdlets
# (run by arc_config_scripts_test.go).
param([string]$Script)
$ErrorActionPreference = "Stop"

function global:Get-ConnectionInformation { [pscustomobject]@{ State = "Connected" } }
$global:Calls = [System.Collections.Generic.List[string]]::new()
$global:Sealers = $null

function global:Get-ArcConfig {
    # No -Identity parameter, as on the real cmdlet: passing one fails to bind.
    param()
    [pscustomobject]@{ Identity = "Default"; ArcTrustedSealers = $global:Sealers }
}
function global:Set-ArcConfig {
    param([Parameter(Mandatory)] $Identity, [Parameter(Mandatory)] [string[]] $ArcTrustedSealers)
    $global:Calls.Add("Set $Identity [$($ArcTrustedSealers -join '|')]")
    $global:Sealers = $ArcTrustedSealers
}
function ConvertTo-B64($v) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -Compress -Depth 5 -InputObject $v))) }
function Run($action, $values) {
    $p = @{ Action = $action; Noun = "ArcConfig"; Identity = "Default"; Properties = (ConvertTo-B64 @("ArcTrustedSealers")) }
    if ($null -ne $values) { $p["Values"] = (ConvertTo-B64 $values) }
    & $Script @p
}

$global:Sealers = "fabrikam.com,contoso.com"
"get joined: $(Run 'Get' $null)"
$global:Sealers = @("a.example", "b.example")
"get list: $(Run 'Get' $null)"
$global:Sealers = $null
"get empty: $(Run 'Get' $null)"
"update: $(Run 'Update' @{ ArcTrustedSealers = @('fabrikam.com', 'contoso.com') })"
"clear: $(Run 'Update' @{ ArcTrustedSealers = @() })"
"no change: $(Run 'Update' @{})"
"calls: $($global:Calls -join '; ')"
"delete: $(Run 'Delete' $null)"
