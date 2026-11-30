# role_assignment_policy.ps1 - runs bridge/scripts/role_assignment_policy.ps1
# against fake cmdlets (run by rbac_scripts_test.go): a change of roles adds
# and removes only the roles that differ.
param([string]$Script)
$ErrorActionPreference = "Stop"

$global:Calls = [System.Collections.Generic.List[string]]::new()
function global:Get-ConnectionInformation { [pscustomobject]@{ State = "Connected" } }
$global:Policy = $null
# Failure switches of the scenarios at the end (each failing cmdlet throws
# before it records a call).
$global:FailRemovePolicy = ""
$global:FailRemoveAssignment = ""
$global:FailRemoveAssignmentText = ""
$global:FailTries = 0
$global:FailNewAssignment = ""
# The first removal of $TimeoutRole times out (every removal with $TimeoutEvery):
# after Exchange removed the assignment ($TimeoutAfterRemoval) or before it did.
# $TimeoutCount counts the timeouts thrown. $FailReadAfterTimeout makes the
# read of the assignments fail once a timeout was thrown. $NoAssignmentName
# makes the assignments come back without a Name.
$global:TimeoutRole = ""
$global:TimeoutAfterRemoval = $false
$global:TimeoutThrown = $false
$global:TimeoutEvery = $false
$global:TimeoutCount = 0
$global:FailReadAfterTimeout = ""
$global:NoAssignmentName = $false
# No real wait between the attempts of Invoke-BridgeRetry.
function global:Start-Sleep { param([int]$Seconds) }
function global:Get-RoleAssignmentPolicy {
    param($Identity)
    if (-not $global:Policy) { throw "The operation couldn't be performed because object '$Identity' couldn't be found." }
    $global:Policy
}
function global:New-RoleAssignmentPolicy {
    param($Name, [string[]]$Roles, $Description, $IsDefault)
    $global:Calls.Add("New $Name Roles=$($Roles -join ',')")
    $global:Policy = [pscustomobject]@{ Name = $Name; Description = "$Description"; IsDefault = [bool]$IsDefault; AssignedRoles = [string[]]$Roles }
}
function global:Set-RoleAssignmentPolicy { param($Identity, $Description, $IsDefault) $global:Calls.Add("SetPolicy $Identity") }
function global:New-ManagementRoleAssignment {
    param($Policy, $Role)
    if ($Role -eq $global:FailNewAssignment) { throw "New-ManagementRoleAssignment failed for $Role." }
    $global:Calls.Add("Add $Role")
    $global:Policy.AssignedRoles = [string[]](@($global:Policy.AssignedRoles) + $Role)
}
function global:Get-ManagementRoleAssignment {
    param($RoleAssignee, $Role)
    if ($global:FailReadAfterTimeout -and $global:TimeoutThrown) { throw $global:FailReadAfterTimeout }
    $roles = if ($Role) { @($Role) } else { @($global:Policy.AssignedRoles) }
    foreach ($r in $roles) {
        $assignmentName = if ($global:NoAssignmentName) { $null } else { "$r-$RoleAssignee" }
        [pscustomobject]@{ Name = $assignmentName; Role = $r; RoleAssigneeName = $RoleAssignee; RoleAssigneeType = "RoleAssignmentPolicy" }
    }
}
# Exchange refuses to remove a policy that still has role assignments.
function global:Remove-RoleAssignmentPolicy {
    param($Identity)
    if (@($global:Policy.AssignedRoles).Count -gt 0) { throw "There is at least one role assignment for this assignment policy." }
    if ($global:FailRemovePolicy) { throw $global:FailRemovePolicy }
    $global:Calls.Add("RemovePolicy $Identity")
}
function global:Remove-ManagementRoleAssignment {
    param([Parameter(ValueFromPipeline)]$InputObject, $Identity)
    process {
        $role = if ($InputObject) { $InputObject.Role } else { $Identity }
        if ($role -eq $global:TimeoutRole -and ($global:TimeoutEvery -or -not $global:TimeoutThrown)) {
            $global:TimeoutThrown = $true
            $global:TimeoutCount++
            # A later timed out call finds the assignment gone and records nothing.
            if ($global:TimeoutAfterRemoval -and @($global:Policy.AssignedRoles) -contains $role) {
                $global:Calls.Add("Remove $role")
                $global:Policy.AssignedRoles = [string[]]@($global:Policy.AssignedRoles | Where-Object { $_ -ne $role })
            }
            throw "The operation has timed out."
        }
        # The real text of a second removal of the same assignment.
        if (@($global:Policy.AssignedRoles) -notcontains $role) {
            throw "||The operation couldn't be performed because object '$role-$($global:Policy.Name)' couldn't be found on 'ex.contoso.com'. Verify the name of the management role assignment and try again. You can retrieve the name of the role assignment using the Get-ManagementRoleAssignment cmdlet."
        }
        if ($role -eq $global:FailRemoveAssignment) {
            $global:FailTries++
            if ($global:FailRemoveAssignmentText) { throw $global:FailRemoveAssignmentText }
            throw "Remove-ManagementRoleAssignment failed for $role."
        }
        $global:Calls.Add("Remove $role")
        $global:Policy.AssignedRoles = [string[]]@($global:Policy.AssignedRoles | Where-Object { $_ -ne $role })
    }
}

function ConvertTo-B64($Object) {
    [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -Compress -InputObject $Object)))
}
"create: " + (& $Script -Action Create -Identity TF-CI-Policy -Values (ConvertTo-B64 @{ Roles = @("MyBaseOptions", "MyVoiceMail") }))
$global:Calls.Clear()
"update: " + (& $Script -Action Update -Identity TF-CI-Policy -Values (ConvertTo-B64 @{ Roles = @("mybaseoptions", "MyTextMessaging") }))
"update calls: " + ($global:Calls -join "; ")
$global:Calls.Clear()
"delete: " + (& $Script -Action Delete -Identity TF-CI-Policy 2>&1)
"delete calls: " + ($global:Calls -join "; ")

# The default policy is refused before any role is removed (Exchange cannot
# remove it, so the roles would be lost for nothing).
$global:Calls.Clear()
"default create: " + (& $Script -Action Create -Identity TF-CI-Default -Values (ConvertTo-B64 @{ Roles = @("MyBaseOptions"); IsDefault = $true }))
$global:Calls.Clear()
$global:LASTEXITCODE = 0
"default: " + (& $Script -Action Delete -Identity TF-CI-Default 2>&1)
"default calls: " + ($global:Calls -join "; ")
"default exit: $LASTEXITCODE"

# A policy already deleted outside Terraform is a success without any call.
$global:Policy = $null
$global:Calls.Clear()
$global:LASTEXITCODE = 0
"gone: " + (& $Script -Action Delete -Identity TF-CI-Gone 2>&1)
"gone calls: " + ($global:Calls -join "; ")
"gone exit: $LASTEXITCODE"

# The live value decides, not what was true at creation.
$null = & $Script -Action Create -Identity TF-CI-Stale -Values (ConvertTo-B64 @{ Roles = @("MyBaseOptions") })
$global:Policy.IsDefault = $true
$global:Calls.Clear()
$global:LASTEXITCODE = 0
"stale: " + (& $Script -Action Delete -Identity TF-CI-Stale 2>&1)
"stale calls: " + ($global:Calls -join "; ")
"stale exit: $LASTEXITCODE"

# The refusal is never taken for "already gone": the name of the policy can
# contain text that Test-BridgeNotFound matches.
$global:Calls.Clear()
$null = & $Script -Action Create -Identity "TF-CI not found" -Values (ConvertTo-B64 @{ Roles = @("MyBaseOptions"); IsDefault = $true })
$global:Calls.Clear()
$global:LASTEXITCODE = 0
"named: " + (& $Script -Action Delete -Identity "TF-CI not found" 2>&1)
"named calls: " + ($global:Calls -join "; ")
"named exit: $LASTEXITCODE"

# A destroy that Exchange refuses (a policy that mailboxes use) gives the
# removed roles back, in the order they were removed. The text is the real one.
function Test-Scenario($Name, $Remove = "", $Assign = "", $New = "", $AssignText = "", $TimeoutRole = "", $TimeoutAfterRemoval = $false, $TimeoutEvery = $false, $ReadFailText = "", $NoName = $false) {
    $null = & $Script -Action Create -Identity TF-CI-InUse -Values (ConvertTo-B64 @{ Roles = @("MyBaseOptions", "MyTextMessaging") })
    $global:Calls.Clear()
    $global:FailRemovePolicy = $Remove
    $global:FailRemoveAssignment = $Assign
    $global:FailRemoveAssignmentText = $AssignText
    $global:FailTries = 0
    $global:FailNewAssignment = $New
    $global:TimeoutRole = $TimeoutRole
    $global:TimeoutAfterRemoval = $TimeoutAfterRemoval
    $global:TimeoutThrown = $false
    $global:TimeoutEvery = $TimeoutEvery
    $global:TimeoutCount = 0
    $global:FailReadAfterTimeout = $ReadFailText
    $global:NoAssignmentName = $NoName
    $global:LASTEXITCODE = 0
    "${Name}: " + (& $Script -Action Delete -Identity TF-CI-InUse 2>&1)
    "$Name calls: " + ($global:Calls -join "; ")
    "$Name exit: $LASTEXITCODE"
    "$Name tries: $($global:FailTries)"
    "$Name timeout: $($global:TimeoutThrown)"
    "$Name timeouts: $($global:TimeoutCount)"
    $global:FailRemovePolicy = ""
    $global:FailRemoveAssignment = ""
    $global:FailRemoveAssignmentText = ""
    $global:FailNewAssignment = ""
    $global:TimeoutRole = ""
    $global:TimeoutAfterRemoval = $false
    $global:TimeoutThrown = $false
    $global:TimeoutEvery = $false
    $global:TimeoutCount = 0
    $global:FailReadAfterTimeout = ""
    $global:NoAssignmentName = $false
}
$inUse = "||Couldn't delete mailbox policy TF-CI-InUse because it is associated with users."
Test-Scenario "inuse" -Remove $inUse
# One role cannot be given back: the others are still tried and it is named.
Test-Scenario "restorefail" -Remove $inUse -New "MyBaseOptions"
# The removal of an assignment fails half way: what was removed comes back.
Test-Scenario "assignfail" -Assign "MyTextMessaging"
# An assignment that is not found while it is removed is an error too (only the
# first read and the removal of the policy mean "already gone"): same restore.
Test-Scenario "assignmissing" -Assign "MyTextMessaging" -AssignText "The operation couldn't be performed because object 'MyTextMessaging-TF-CI-InUse' couldn't be found."
# The same, with the real text of Exchange: it contains "try again", which
# Invoke-BridgeRetry takes for a transient error, so the removal must not be
# sent again (tries: 1) and the first "not found" stays an error.
Test-Scenario "assignmissingreal" -Assign "MyTextMessaging" -AssignText "||The operation couldn't be performed because object 'MyTextMessaging-TF-CI-InUse' couldn't be found on 'ex.contoso.com'. Verify the name of the management role assignment and try again. You can retrieve the name of the role assignment using the Get-ManagementRoleAssignment cmdlet."
# The policy vanishes when its removal is attempted (assignments already removed): success, nothing back.
Test-Scenario "vanished" -Remove "The operation couldn't be performed because object 'TF-CI-InUse' couldn't be found."
# A removal that timed out after Exchange processed it answers "not found" when
# it is sent again: it counts as removed, so its role comes back as well.
Test-Scenario "retried" -Remove $inUse -TimeoutRole "MyBaseOptions" -TimeoutAfterRemoval $true
# A removal that timed out before Exchange processed it succeeds when sent again.
Test-Scenario "retriedok" -TimeoutRole "MyBaseOptions" -TimeoutAfterRemoval $false
# Every attempt at a role times out, and Exchange removed the assignment during
# the first one: the role is read again after the last attempt, found gone, and
# counted as removed, so it comes back when the policy cannot be removed.
Test-Scenario "lastgone" -Remove $inUse -TimeoutRole "MyBaseOptions" -TimeoutAfterRemoval $true -TimeoutEvery $true
# The same timeouts, and nothing else fails: the destroy succeeds, nothing comes back.
Test-Scenario "lastgoneok" -TimeoutRole "MyBaseOptions" -TimeoutAfterRemoval $true -TimeoutEvery $true
# Every attempt times out before Exchange removed anything: the assignment is
# still there, the error is the timeout, and only the role removed before comes back.
Test-Scenario "laststill" -TimeoutRole "MyTextMessaging" -TimeoutAfterRemoval $false -TimeoutEvery $true
# The read after the last attempt fails: the error shown is the timeout of the
# removal, and the role (removed, but this cannot be known) is not counted.
Test-Scenario "lastreadfail" -TimeoutRole "MyTextMessaging" -TimeoutAfterRemoval $true -TimeoutEvery $true -ReadFailText "Get-ManagementRoleAssignment failed."
# The assignments come back without a Name: they cannot be compared after the
# last attempt, so the role is not counted (the error of the removal stands).
Test-Scenario "lastnoname" -TimeoutRole "MyTextMessaging" -TimeoutAfterRemoval $true -TimeoutEvery $true -NoName $true
