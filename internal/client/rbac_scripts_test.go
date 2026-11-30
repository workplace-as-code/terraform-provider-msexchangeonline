package client

import (
	"os/exec"
	"strings"
	"testing"
)

// runStub runs a testdata script that fakes Exchange cmdlets around a bridge script.
func runStub(t *testing.T, stub, script string) string {
	t.Helper()
	if _, err := exec.LookPath("pwsh"); err != nil {
		t.Skip("pwsh is not installed")
	}
	out, err := exec.Command("pwsh", "-NoProfile", "-NonInteractive",
		"-File", "testdata/"+stub, "-Script", "../../bridge/scripts/"+script).CombinedOutput()
	if err != nil {
		t.Fatalf("%v: %s", err, out)
	}
	return string(out)
}

func expectLines(t *testing.T, out string, want ...string) {
	t.Helper()
	for _, w := range want {
		if !strings.Contains(out, w) {
			t.Errorf("missing %q in:\n%s", w, out)
		}
	}
}

// TestNotFoundIsAMissingObject guards Test-BridgeNotFound (common.ps1): a
// missing object makes the resource leave the state, an unknown or unreachable
// server is an error.
func TestNotFoundIsAMissingObject(t *testing.T) {
	out := runStub(t, "not_found.ps1", "common.ps1")
	expectLines(t, out, "object: True", "graph: True", "server: False", "network: False", "denied: False")
}

// TestRBACListSkipsBuiltIn guards list.ps1: terraform query lists custom role
// groups and roles only, so the generated configuration never manages the
// built-in ones.
func TestRBACListSkipsBuiltIn(t *testing.T) {
	out := runStub(t, "list_rbac.ps1", "list.ps1")
	expectLines(t, out, `role groups: ["TF-CI-RoleGroup"]`, `roles: ["TF-CI-Role"]`)
}

// TestManagementRoleScript guards management_role.ps1: the role entries match
// the configuration with the fewest calls, the case of a cmdlet never causes a
// change, and built-in roles are refused.
func TestManagementRoleScript(t *testing.T) {
	out := runStub(t, "management_role.ps1", "management_role.ps1")
	expectLines(t, out,
		"create calls: New TF-CI-Role Parent=Mail Recipients EnabledCmdlets=Get-Mailbox,Set-User; "+
			`SetEntry TF-CI-Role\Set-User Identity,Phone`,
		`"Cmdlets":["Get-Mailbox","Set-User"]`,
		`"CmdletParameters":{"Set-User":["Identity","Phone"]}`,
		`update calls: Add TF-CI-Role\Get-User; Remove TF-CI-Role\Set-User`,
		`"Cmdlets":["Get-Mailbox","Get-User"]`,
		`restrict calls: Add TF-CI-Role\Set-User; SetEntry TF-CI-Role\Set-User Identity,Phone`,
		`unrestrict calls: SetEntry TF-CI-Role\Set-User Department,Identity,MobilePhone,Phone`,
		"Mail Recipients is a built-in role: only custom roles can be managed",
		"New-Mailbox is not in the parent role Mail Recipients",
		"notinparent calls: \n",
		"Set-User in the parent role has no parameter Bogus",
		"badparam calls: []",
	)
}

// TestRoleAssignmentScript guards management_role_assignment.ps1.
func TestRoleAssignmentScript(t *testing.T) {
	out := runStub(t, "management_role_assignment.ps1", "management_role_assignment.ps1")
	expectLines(t, out,
		"group calls: New CustomRecipientWriteScope=TF-CI-Scope,Role=TF-CI-Role,SecurityGroup=TF-CI-RoleGroup",
		`"RoleGroup":"TF-CI-RoleGroup"`,
		`"CustomRecipientWriteScope":"TF-CI-Scope"`,
		"app calls: New App=11111111-2222-3333-4444-555555555555,CustomResourceScope=TF-CI-Scope,Role=Application Mail.Read",
		`"App":"11111111-2222-3333-4444-555555555555"`,
		"unscope calls: Set Enabled=False,RecipientRelativeWriteScope=Organization",
		`"RecipientRelativeWriteScope":"Organization"`,
		`au: {"Name":"TF-CI-AU","Role":"Mail Recipients","RoleGroup":"TF-CI-RoleGroup","App":"","CustomRecipientWriteScope":"",`+
			`"ExclusiveRecipientWriteScope":"","CustomResourceScope":"","RecipientAdministrativeUnitScope":"au-1111",`+
			`"RecipientGroupScope":""`,
		`group: {"Name":"TF-CI-Group","Role":"Mail Recipients","RoleGroup":"TF-CI-RoleGroup","App":"","CustomRecipientWriteScope":"",`+
			`"ExclusiveRecipientWriteScope":"","CustomResourceScope":"","RecipientAdministrativeUnitScope":"",`+
			`"RecipientGroupScope":"Helpdesk Users"`,
	)
}

// TestRoleAssignmentListSkipsBuiltIn: terraform query lists the regular
// assignments of custom role groups and of applications only.
func TestRoleAssignmentListSkipsBuiltIn(t *testing.T) {
	out := runStub(t, "list_rbac.ps1", "list.ps1")
	expectLines(t, out, `assignments: ["TF-CI-Role-TF-CI-RoleGroup","Application Mail.Read-TF-CI-App"]`)
}

// TestServicePrincipalScript guards service_principal.ps1.
func TestServicePrincipalScript(t *testing.T) {
	out := runStub(t, "service_principal.ps1", "service_principal.ps1")
	expectLines(t, out,
		"missing: []",
		`create: {"AppId":"11111111-2222-3333-4444-555555555555","ObjectId":"obj-1","DisplayName":"TF-CI-App"}`,
		`"DisplayName":"TF-CI-App-2"`,
		"delete: {}",
		"calls: New AppId=11111111-2222-3333-4444-555555555555,DisplayName=TF-CI-App,ObjectId=obj-1; "+
			"Set sp-obj-1 DisplayName=TF-CI-App-2; Remove sp-obj-1",
	)
}

// TestRoleAssignmentPolicyRoles guards role_assignment_policy.ps1: only the
// roles that differ are added or removed, whatever their case.
func TestRoleAssignmentPolicyRoles(t *testing.T) {
	out := runStub(t, "role_assignment_policy.ps1", "role_assignment_policy.ps1")
	expectLines(t, out,
		`"Roles":["MyBaseOptions","MyVoiceMail"]`,
		"update calls: Add MyTextMessaging; Remove MyVoiceMail",
		`"Roles":["MyBaseOptions","MyTextMessaging"]`,
		"delete: {}",
		"delete calls: Remove MyBaseOptions; Remove MyTextMessaging; RemovePolicy TF-CI-Policy",
	)
}

// TestRoleAssignmentPolicyDefaultIsNotDeleted guards the "Delete" branch of
// role_assignment_policy.ps1: Exchange cannot remove the default policy, so
// the script refuses it before removing any role, trusting the live IsDefault.
// A policy that is already gone is still a success.
func TestRoleAssignmentPolicyDefaultIsNotDeleted(t *testing.T) {
	out := runStub(t, "role_assignment_policy.ps1", "role_assignment_policy.ps1")
	expectLines(t, out,
		"RoleAssignmentPolicy Delete failed: TF-CI-Default is the default role assignment policy: ",
		"default calls: \n",
		"default exit: 1",
		"gone: {}",
		"gone calls: \n",
		"gone exit: 0",
		"stale calls: \n",
		"stale exit: 1",
		"named calls: \n",
		"named exit: 1",
	)
}

// TestRoleAssignmentPolicyDeleteRestoresRoles guards the "Delete" branch of
// role_assignment_policy.ps1: the roles removed before Exchange refuses the
// removal of the policy (mailboxes use it) are given back, the message stays
// the one of Exchange, and a role that cannot be given back is named. A policy
// that vanishes at the last step is still a success, but a not-found error from
// anywhere else is an error (the roles come back), except a removal that answers
// not-found after a retry: it was done by an earlier attempt and its role comes back too,
// or a removal whose assignment is gone when read again after the last attempt (#72).
func TestRoleAssignmentPolicyDeleteRestoresRoles(t *testing.T) {
	out := runStub(t, "role_assignment_policy.ps1", "role_assignment_policy.ps1")
	expectLines(t, out,
		"RoleAssignmentPolicy Delete failed: ||Couldn't delete mailbox policy TF-CI-InUse because it is associated with users.",
		"inuse calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyBaseOptions; Add MyTextMessaging\n",
		"inuse exit: 1",
		"restorefail calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyTextMessaging\n",
		"restorefail exit: 1",
		"The role 'MyBaseOptions' could not be given back: New-ManagementRoleAssignment failed for MyBaseOptions.",
		"RoleAssignmentPolicy Delete failed: Remove-ManagementRoleAssignment failed for MyTextMessaging.",
		"assignfail calls: Remove MyBaseOptions; Add MyBaseOptions\n",
		"assignfail exit: 1",
		"RoleAssignmentPolicy Delete failed: The operation couldn't be performed because object 'MyTextMessaging-TF-CI-InUse' couldn't be found.",
		"assignmissing calls: Remove MyBaseOptions; Add MyBaseOptions\n",
		"assignmissing exit: 1",
		"RoleAssignmentPolicy Delete failed: ||The operation couldn't be performed because object 'MyTextMessaging-TF-CI-InUse' couldn't be found on 'ex.contoso.com'.",
		"assignmissingreal calls: Remove MyBaseOptions; Add MyBaseOptions\n",
		"assignmissingreal exit: 1",
		"assignmissingreal tries: 1",
		"vanished: {}",
		"vanished calls: Remove MyBaseOptions; Remove MyTextMessaging\n",
		"vanished exit: 0",
		"retried calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyBaseOptions; Add MyTextMessaging\n",
		"retried exit: 1",
		"retried timeout: True",
		"retriedok: {}",
		"retriedok calls: Remove MyBaseOptions; Remove MyTextMessaging; RemovePolicy TF-CI-InUse\n",
		"retriedok exit: 0",
		"retriedok timeout: True",
		// Every attempt times out and Exchange removed the assignment during the
		// first: the read after the last attempt finds it gone, so it counts as removed.
		"lastgone calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyBaseOptions; Add MyTextMessaging\n",
		"lastgone exit: 1",
		"lastgone timeouts: 4",
		"lastgoneok: {}",
		"lastgoneok calls: Remove MyBaseOptions; Remove MyTextMessaging; RemovePolicy TF-CI-InUse\n",
		"lastgoneok exit: 0",
		"lastgoneok timeouts: 4",
		// Nothing was removed: the assignment is still there, the role is not counted.
		"RoleAssignmentPolicy Delete failed: The operation has timed out.",
		"laststill calls: Remove MyBaseOptions; Add MyBaseOptions\n",
		"laststill exit: 1",
		"laststill timeouts: 4",
		// The read fails: the role of the timed out removal is not counted, and the
		// error shown is the one of the removal.
		"lastreadfail calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyBaseOptions\n",
		"lastreadfail exit: 1",
		"lastreadfail timeouts: 4",
		// The assignments have no Name: nothing to compare, the role is not counted.
		"lastnoname calls: Remove MyBaseOptions; Remove MyTextMessaging; Add MyBaseOptions\n",
		"lastnoname exit: 1",
		"lastnoname timeouts: 4",
	)
	// expectLines only checks Contains: the message of Exchange for a policy that
	// mailboxes use must come out of inuse, restorefail, retried and lastgone, no other.
	inUse := "RoleAssignmentPolicy Delete failed: ||Couldn't delete mailbox policy TF-CI-InUse because it is associated with users."
	if n := strings.Count(out, inUse); n != 4 {
		t.Errorf("message of a policy in use printed %d times, want 4 (inuse, restorefail, retried, lastgone)", n)
	}
	// Same for the timeout: the stub prints it on its own line, so it must come out
	// of laststill, lastreadfail and lastnoname, one each, and from no other scenario.
	timedOut := "RoleAssignmentPolicy Delete failed: The operation has timed out."
	if n := strings.Count(out, timedOut); n != 3 {
		t.Errorf("timeout message printed %d times, want 3 (laststill, lastreadfail, lastnoname)", n)
	}
	if strings.Contains(out, "Get-ManagementRoleAssignment failed.") {
		t.Errorf("the error of the read after the last attempt was shown, want the timeout of the removal:\n%s", out)
	}
}

// TestOmeConfigurationScript guards ome_configuration.ps1.
func TestOmeConfigurationScript(t *testing.T) {
	out := runStub(t, "ome_configuration.ps1", "ome_configuration.ps1")
	expectLines(t, out,
		`default: {"Name":"OME Configuration","DisclaimerText":"Confidential"`,
		"default delete: {}",
		`"Image":"iVBORw==","ExternalMailExpiryInDays":7`,
		"custom delete: {}",
		"calls: Set OME Configuration DisclaimerText=String; New TF-CI-OME ExternalMailExpiryInDays=Int32,Image=Byte[]; Remove TF-CI-OME",
	)
}

// TestManagementRoleInfoScript guards management_role_info.ps1: built-in roles
// are read like custom ones, and a missing role is empty output.
func TestManagementRoleInfoScript(t *testing.T) {
	out := runStub(t, "management_role_info.ps1", "management_role_info.ps1")
	expectLines(t, out,
		`builtin: {"Name":"Transport Rules","Description":"Built in","Parent":"","BuiltIn":true,"Cmdlets":["Get-Mailbox","Set-User"]}`,
		`custom: {"Name":"TF-CI-Role","Description":"","Parent":"Mail Recipients","BuiltIn":false,"Cmdlets":["Get-Mailbox","Set-User"]}`,
		"missing: []",
	)
}
