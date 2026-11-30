# role_assignment_policy.ps1 - role assignment policies and their end-user
# roles. The policy owns its role assignments: Update adds and removes them to
# match Roles.
#
#   -Identity  policy name
#   -Values    base64 JSON: Roles, Description, IsDefault
#
# Output: Name, Description, IsDefault, Roles (sorted).

param(
    [string]$TenantId              = "",
    [string]$ClientId              = "",
    [string]$CertificateThumbprint = "",
    [string]$CertificatePath       = "",
    [string]$CertificatePassword   = "",
    [string]$Environment           = "global",

    [Parameter(Mandatory)] [ValidateSet("Get","Create","Update","Delete")] [string]$Action,

    [Parameter(Mandatory)] [string]$Identity,
    [string]$Values = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot/auth.ps1" -TenantId $TenantId -ClientId $ClientId -CertificatePath $CertificatePath -CertificatePassword $CertificatePassword -CertificateThumbprint $CertificateThumbprint -Environment $Environment
. "$PSScriptRoot/common.ps1"

$wanted = if ($Values) { ConvertFrom-Json -InputObject ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Values))) } else { $null }

# Get-BridgePolicyRoles returns the names of the roles of the policy.
function Get-BridgePolicyRoles($Policy) {
    [string[]]@(@(Get-BridgeProp $Policy "AssignedRoles" @()) | ForEach-Object {
        # A role may come back as an identity ("\MyBaseOptions"): keep the name.
        @("$_" -split '\\' | Where-Object { $_ })[-1]
    } | Sort-Object)
}

function Read-BridgePolicy {
    $p = Invoke-BridgeRetry { Get-RoleAssignmentPolicy -Identity $Identity }
    ConvertTo-Json -Compress -InputObject ([ordered]@{
        Name        = [string]$p.Name
        Description = [string](Get-BridgeProp $p "Description" "")
        IsDefault   = [bool](Get-BridgeProp $p "IsDefault" $false)
        Roles       = Get-BridgePolicyRoles $p
    })
}

try {
    switch ($Action) {
        "Get" {
            try { Read-BridgePolicy } catch {
                if (Test-BridgeNotFound $_.Exception.Message) { exit 0 }
                throw
            }
        }

        "Create" {
            $new = @{ Name = $Identity; Roles = [string[]]@($wanted.Roles) }
            if ($null -ne $wanted.PSObject.Properties["Description"]) { $new.Description = $wanted.Description }
            if ($null -ne $wanted.PSObject.Properties["IsDefault"] -and $wanted.IsDefault) { $new.IsDefault = $true }
            Invoke-BridgeRetry -Create { New-RoleAssignmentPolicy @new | Out-Null }
            Read-BridgePolicy
        }

        "Update" {
            $p = Invoke-BridgeRetry { Get-RoleAssignmentPolicy -Identity $Identity }
            $set = @{}
            if ($null -ne $wanted.PSObject.Properties["Description"] -and [string](Get-BridgeProp $p "Description" "") -ne $wanted.Description) {
                $set.Description = $wanted.Description
            }
            if ($null -ne $wanted.PSObject.Properties["IsDefault"] -and $wanted.IsDefault -and -not [bool](Get-BridgeProp $p "IsDefault" $false)) {
                $set.IsDefault = $true
            }
            if ($set.Count -gt 0) { Invoke-BridgeRetry { Set-RoleAssignmentPolicy -Identity $Identity @set } }

            $current = Get-BridgePolicyRoles $p
            foreach ($role in @($wanted.Roles)) {
                if (@($current | Where-Object { $_ -ieq $role }).Count -eq 0) {
                    Invoke-BridgeRetry -Create { New-ManagementRoleAssignment -Policy $Identity -Role $role | Out-Null }
                }
            }
            foreach ($role in $current) {
                if (@($wanted.Roles | Where-Object { $_ -ieq $role }).Count -eq 0) {
                    Invoke-BridgeRetry {
                        Get-ManagementRoleAssignment -RoleAssignee $Identity -Role $role |
                            Where-Object { [string](Get-BridgeProp $_ "RoleAssigneeType" "") -eq "RoleAssignmentPolicy" } |
                            Remove-ManagementRoleAssignment
                    }
                }
            }
            Read-BridgePolicy
        }

        "Delete" {
            # Exchange refuses to remove a policy that still has role
            # assignments: remove them first. It also refuses the default
            # policy, so that one is refused here, before its roles are removed
            # (they would be lost for nothing). The live flag decides, and a
            # policy that is already gone ends in the catch below. The refusal
            # is flagged so that the catch never takes it for "already gone":
            # the message carries the policy name, which can contain text that
            # Test-BridgeNotFound matches.
            # Exchange also refuses to remove a policy that mailboxes use,
            # after the assignments are gone: the roles removed so far are
            # given back then, and the message of Exchange is still the error.
            # "Not found" means "already gone" only before anything is removed
            # (the first read) and for the removal of the policy itself; from
            # any other call it is an error, and the roles come back. Two
            # exceptions: a removal that answers "not found" after it was sent
            # again (timeout) was done by an earlier attempt, and a removal whose
            # assignment is gone when read after the last attempt: both count as removed.
            $refused = $false
            $notFoundIsGone = $true
            $removed = [System.Collections.Generic.List[string]]::new()
            try {
                $p = Invoke-BridgeRetry { Get-RoleAssignmentPolicy -Identity $Identity }
                $notFoundIsGone = $false
                if ([bool](Get-BridgeProp $p "IsDefault" $false)) {
                    $refused = $true
                    throw "$Identity is the default role assignment policy: set is_default on another policy first, or stop managing it with a removed block (destroy = false)."
                }
                $assignments = @(Invoke-BridgeRetry { Get-ManagementRoleAssignment -RoleAssignee $Identity } |
                    Where-Object { [string](Get-BridgeProp $_ "RoleAssigneeType" "") -eq "RoleAssignmentPolicy" })
                foreach ($a in $assignments) {
                    # A role may come back as an identity ("\MyBaseOptions"): keep the name.
                    # Read it before the removal, so a failure there cannot lose it.
                    $roleText = [string](Get-BridgeProp $a "Role" "")
                    $parts = @($roleText -split '\\' | Where-Object { $_ })
                    $name = if ($parts.Count) { $parts[-1] }
                    # [ref] variables: a plain $tries++ would write a copy in the child scope.
                    # "Not found" is decided inside the scriptblock, so Invoke-BridgeRetry never
                    # sees it (the text of Exchange contains "try again", which it would retry).
                    $tries = [ref]0
                    $missing = [ref]$null
                    # When the removal gives up (the last attempt timed out, or
                    # any other error), Exchange may have done it: the assignments
                    # are read again, and a removal whose assignment is gone counts
                    # as done (it is given back later if the destroy fails). Still
                    # there, or the read fails: the error of the removal stands,
                    # never the one of the read.
                    try {
                        Invoke-BridgeRetry {
                            $tries.Value++
                            try { $a | Remove-ManagementRoleAssignment } catch {
                                if (-not (Test-BridgeNotFound $_.Exception.Message)) { throw }
                                if ($tries.Value -eq 1) { $missing.Value = $_ }
                            }
                        }
                    } catch {
                        $failure = $_
                        $assignmentName = [string](Get-BridgeProp $a "Name" "")
                        if (-not $assignmentName) { throw $failure }
                        try {
                            $left = @(Invoke-BridgeRetry { Get-ManagementRoleAssignment -RoleAssignee $Identity } |
                                Where-Object { [string](Get-BridgeProp $_ "Name" "") -eq $assignmentName })
                        } catch {
                            throw $failure
                        }
                        if ($left.Count -gt 0) { throw $failure }
                    }
                    if ($missing.Value) { throw $missing.Value }
                    if ($name) { $removed.Add($name) }
                }
                $notFoundIsGone = $true
                Remove-RoleAssignmentPolicy -Identity $Identity
            } catch {
                $message = $_.Exception.Message
                if ($refused -or -not ($notFoundIsGone -and (Test-BridgeNotFound $message))) {
                    foreach ($role in $removed) {
                        try {
                            Invoke-BridgeRetry -Create { New-ManagementRoleAssignment -Policy $Identity -Role $role | Out-Null }
                        } catch {
                            $message += " The role '$role' could not be given back: $($_.Exception.Message)"
                        }
                    }
                    throw $message
                }
            }
            "{}"
        }
    }
} catch {
    [Console]::Error.WriteLine("RoleAssignmentPolicy $Action failed: $($_.Exception.Message)")
    exit 1
}
