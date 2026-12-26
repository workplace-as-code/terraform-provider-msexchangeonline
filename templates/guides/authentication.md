---
page_title: "Authentication Guide"
subcategory: "Guides"
---

# Authentication Guide

The provider connects to Exchange Online with **app-only authentication**: an Entra ID app registration or an Azure managed identity, not a user account. This page helps you choose how the provider proves who it is, then covers the setup every method shares: the app registration and its Exchange permissions.

## Choose a Method

| Method | `auth_method` | Works from | Secret stored where Terraform runs | Renewal |
|---|---|---|---|---|
| Certificate: `.pfx` file, base64 content or Windows certificate store | `client_certificate` (default) | Anywhere: workstations, internal CI runners, servers | The `.pfx` and its password | Upload a new certificate before the old one expires (1 to 2 years) |
| OIDC from GitHub Actions | `oidc_github` | GitHub Actions jobs | Nothing | None: GitHub issues a token for each job |
| OIDC from another platform | `oidc` | A CI platform or cluster whose OIDC issuer Entra ID can reach over the internet | Nothing | None: the platform issues the token |
| Managed identity | `managed_identity` | Azure VMs and other Azure compute, Azure Arc-enabled servers | Nothing | None: Azure manages the identity's credential |

- **Internal CI (an on-premises GitLab or Jenkins), workstations, servers**: use a certificate. OIDC needs Entra ID to download the signing keys of the platform that issues the token, over public HTTPS: an internal platform cannot be reached. See [Certificate authentication](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_client_certificate).
- **GitHub Actions**: use `oidc_github`. Nothing to store in GitHub, nothing to renew, and Entra ID only accepts tokens from the repository and environment you declare. See [OIDC with GitHub Actions](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_oidc_github).
- **gitlab.com, Kubernetes, another platform with a public OIDC issuer**: use `oidc`. See [OIDC with any platform](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_oidc).
- **Terraform runs on an Azure VM, a runner hosted in Azure or an Azure Arc-enabled server**: use `managed_identity`. No app registration and nothing to store: the machine's identity connects. See [Managed identity](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_managed_identity).

The provider does not offer client secrets: a certificate, OIDC or a managed identity avoids storing a password-like credential.

---

## Step 1 — Create an App Registration in Entra ID

Every method except `managed_identity` uses the same app registration. With a managed identity, the identity replaces the app registration: follow the [Managed identity guide](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_managed_identity), which grants `Exchange.ManageAsApp` with Microsoft Graph, then come back to step 2 with the identity's client ID and Object ID. The names below (`terraform-msexchangeonline`) are suggestions: any name works.

1. Go to **Entra admin center → App registrations → New registration**
2. Name: `terraform-msexchangeonline`, supported account types: **Single tenant**, then **Register**
3. Note the **Application (client) ID** and the tenant's primary `.onmicrosoft.com` domain (**Entra admin center → Identity → Settings → Domain names**). The provider's `tenant_id` must be that domain: `Connect-ExchangeOnline` does not accept a tenant GUID.
4. Under **API permissions → Add a permission → APIs my organization uses**, select **Office 365 Exchange Online → Application permissions → Exchange.ManageAsApp**
5. Click **Grant admin consent**, then remove the default delegated `User.Read` permission

`Exchange.ManageAsApp` grants no rights by itself: it only lets the app open an Exchange Online PowerShell session. What the session can do comes from the roles assigned in the next step.

Do not add `Exchange.ManageAsAppV2` or `Exchange.AdminAPI.ManageAsApp`: they are for the Exchange Online Admin REST API, which the provider does not use.

## Step 2 — Grant Exchange Permissions

Choose one option.

### Option A — Least-privilege role group (recommended)

A role group that holds only the management roles that contain the cmdlets the provider runs. Unlike Exchange Administrator, it cannot create, delete or change mailboxes and other recipients. The tables of Roles and cmdlets list what the provider needs; Create the role group shows the commands. Each resource page names the role it needs.

#### Roles and cmdlets

`*-Noun` stands for every verb the provider runs on that noun (`Get-`, `New-`, `Set-`, `Remove-`, and `Enable-` and `Disable-` for rules). A full name stands for that cmdlet only.

| **Role** | cmdlets |
|---|---|
| **Address Lists** | `*-AddressBookPolicy`, `*-AddressList`, `*-GlobalAddressList`, `*-OfflineAddressBook` |
| **E-Mail Address Policies** | `*-EmailAddressPolicy` |
| **Information Rights Management** | `*-IRMConfiguration` |
| **Journaling** | `*-JournalRule`, `Get-Recipient` |
| **Organization Configuration** | `*-ApplicationAccessPolicy`, `*-ExternalInOutlook`, `*-OrganizationConfig`, `*-SmimeConfig` |
| **Organization Transport Settings** | `*-IntraOrganizationConnector`, `*-TransportConfig` |
| **Recipient Policies** | `*-AuthenticationPolicy`, `*-MobileDeviceMailboxPolicy`, `*-OwaMailboxPolicy` |
| **Remote and Accepted Domains** | `*-AcceptedDomain`, `*-InboundConnector`, `*-OnPremisesOrganization`, `*-OutboundConnector`, `*-RemoteDomain` |
| **Transport Hygiene** | `*-ATPProtectionPolicyRule`, `*-AntiPhishPolicy`, `*-AntiPhishRule`, `*-ArcConfig`, `*-DkimSigningConfig`, `*-EOPProtectionPolicyRule`, `*-HostedConnectionFilterPolicy`, `*-HostedContentFilterPolicy`, `*-HostedContentFilterRule`, `*-HostedOutboundSpamFilterPolicy`, `*-HostedOutboundSpamFilterRule`, `*-MalwareFilterPolicy`, `*-MalwareFilterRule`, `*-QuarantinePolicy`, `*-ReportSubmissionPolicy`, `*-ReportSubmissionRule`, `*-SafeAttachmentPolicy`, `*-SafeAttachmentRule`, `*-SafeLinksPolicy`, `*-SafeLinksRule`, `*-TenantAllowBlockListItems`, `*-TenantAllowBlockListSpoofItems` |
| **Transport Rules** | `*-MessageClassification`, `*-OMEConfiguration`, `*-TransportRule` |

When a built-in role grants much more than the provider needs, create a custom role from it that keeps only the provider's cmdlets:

| Custom role | From | The built-in role can also | cmdlets |
|---|---|---|---|
| `terraform-msexchangeonline Retention` | **Retention Management** | Lift litigation holds and disable accounts | `Get-Mailbox`, `Get-RetentionPolicy`, `New-RetentionPolicy`, `Remove-RetentionPolicy`, `Set-RetentionPolicy`, `Get-RetentionPolicyTag`, `New-RetentionPolicyTag`, `Remove-RetentionPolicyTag`, `Set-RetentionPolicyTag` |
| `terraform-msexchangeonline Mailbox Plans` | **Mail Recipients** | Change every mailbox, user and group | `Get-CASMailboxPlan`, `Set-CASMailboxPlan`, `Get-MailboxPlan`, `Set-MailboxPlan` |
| `terraform-msexchangeonline ActiveSync` | **Organization Client Access** | Change the protocols of each mailbox and trust partner applications | `Get-ActiveSyncDeviceAccessRule`, `New-ActiveSyncDeviceAccessRule`, `Remove-ActiveSyncDeviceAccessRule`, `Set-ActiveSyncDeviceAccessRule`, `Get-ActiveSyncOrganizationSettings`, `Set-ActiveSyncOrganizationSettings` |
| `terraform-msexchangeonline Sharing` | **Federated Sharing** | Change the federation trust and the hybrid free/busy settings | `Get-OrganizationRelationship`, `New-OrganizationRelationship`, `Remove-OrganizationRelationship`, `Set-OrganizationRelationship`, `Get-SharingPolicy`, `New-SharingPolicy`, `Remove-SharingPolicy`, `Set-SharingPolicy` |
| `terraform-msexchangeonline Audit Log` | **Audit Logs** | Search the whole audit log and exclude a mailbox from it | `Get-AdminAuditLogConfig`, `Set-AdminAuditLogConfig` |
| `terraform-msexchangeonline Mail Tips` | **Mail Tips** | Manage availability address spaces and organization relationships | `Get-OrganizationConfig`, `Set-OrganizationConfig` |

The role names are suggestions: the provider does not depend on them. **Mail Tips** is the only role with the `MailTipsAllTipsEnabled` parameter (`mail_tips_all_tips_enabled`): the app needs it next to **Organization Configuration**.

The Exchange RBAC resources (management scopes, management roles, role groups, role assignments, role assignment policies and service principals) need **Role Management**. It lets the app grant itself any other role, which amounts to Exchange administrator rights: give it only to the app of the pipeline that manages the Exchange delegation.

| **Role** | cmdlets |
|---|---|
| **Role Management** | `*-ManagementRole`, `*-ManagementRoleAssignment`, `*-ManagementRoleEntry`, `*-ManagementScope`, `*-RoleAssignmentPolicy`, `*-RoleGroup`, `*-ServicePrincipal` |

Exchange also requires a **delegating assignment** of each role the app hands out: to create a custom role from a parent, or to assign a role to a role group, an application or a role assignment policy. Give it to the role group, or to the app's service principal for the Application roles (RBAC for Applications, a name that starts or ends with `Application`), which Exchange refuses on a role group.

#### Create the role group

You need the Object ID of the app's **service principal**: **Entra admin center → Enterprise applications → terraform-msexchangeonline → Object ID**. It differs from the Object ID shown under App registrations.

Connect to Exchange Online PowerShell as an administrator who can manage roles (Organization Management). First create each custom role you need: a child role starts with every entry of its parent, so remove the others (one call each: **Mail Recipients** has hundreds, this takes minutes).

```powershell
Connect-ExchangeOnline

$parent = "Audit Logs"
$role = "terraform-msexchangeonline Audit Log"
$keep = "Get-AdminAuditLogConfig", "Set-AdminAuditLogConfig"
New-ManagementRole -Name $role -Parent $parent
$remove = @(Get-ManagementRoleEntry "$role\*" | ForEach-Object { [string]$_.Name } |
    Where-Object { $keep -notcontains $_ })
foreach ($cmdlet in $remove) {
    Remove-ManagementRoleEntry -Identity "$role\$cmdlet" -Confirm:$false
}
```

Then create the role group with the roles you need, the custom roles included, and add the app to it:

```powershell
$roles = "Transport Rules", "Transport Hygiene", "terraform-msexchangeonline Audit Log"
New-RoleGroup -Name "terraform-msexchangeonline" -Roles $roles

$sp = New-ServicePrincipal -AppId "<client-id>" -ObjectId "<enterprise-app-object-id>" `
    -DisplayName "terraform-msexchangeonline"
Add-RoleGroupMember -Identity "terraform-msexchangeonline" -Member $sp.Identity
```

With **Role Management**, add the delegating assignments of the roles the app hands out:

```powershell
New-ManagementRoleAssignment -SecurityGroup "terraform-msexchangeonline" `
    -Role "Mail Recipients" -Delegating
New-ManagementRoleAssignment -App $sp.Identity -Role "Application Mail.Send" -Delegating
```

After upgrading the provider, compare the tables with the roles of the group: a new version can need more roles.

### Option B — Exchange Administrator role

Simpler, but broader: the app can run every Exchange Online cmdlet, including mailbox and recipient management.

1. **Entra admin center → Roles & admins → Exchange Administrator → Add assignments**
2. Select the app registration and assign

Exchange can take several hours to apply a role assignment, and longer to apply a removal.

### Microsoft 365 cross-tenant access policy

[`msexchangeonline_cross_tenant_partner`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/cross_tenant_partner) calls Microsoft Graph instead of Exchange: the app needs the Microsoft Graph application permission `Policy.ReadWrite.CrossTenantCapability` (with admin consent) and the Microsoft Entra role **Exchange Administrator**, which Microsoft Graph requires for these capabilities, also to read them. Its list resource also needs `Policy.Read.All`.

## Step 3 — Give the App Its Credential

Follow the guide of the method you chose:

- [Certificate authentication](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_client_certificate): generate a certificate, upload its public key to the app, give the `.pfx` to the provider.
- [OIDC with GitHub Actions](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_oidc_github): declare which repository and environment the app trusts.
- [OIDC with any platform](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_oidc): declare which issuer and subject the app trusts.
- [Managed identity](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/auth_managed_identity): nothing to give, the identity has no credential to store. Configure the provider as step 4 of that guide shows.

---

## Provider Settings

Values set in the `provider` block take precedence over environment variables. Environment variables are only used for attributes left unset in HCL.

| Attribute | Environment variable | Methods |
|---|---|---|
| `tenant_id` | `EXCHANGE_TENANT_ID` | All (required) |
| `client_id` | `EXCHANGE_CLIENT_ID` | All, required except with `managed_identity`, where it selects a user-assigned identity |
| `auth_method` | `EXCHANGE_AUTH_METHOD` | All (default `client_certificate`) |
| `certificate_path`, `certificate_base64`, `certificate_thumbprint`, `certificate_password` | `EXCHANGE_CERTIFICATE_PATH`, `EXCHANGE_CERTIFICATE_BASE64`, `EXCHANGE_CERTIFICATE_THUMBPRINT`, `EXCHANGE_CERTIFICATE_PASSWORD` | `client_certificate` |
| `oidc_token`, `oidc_token_file_path` | `EXCHANGE_OIDC_TOKEN`, `EXCHANGE_OIDC_TOKEN_FILE_PATH` | `oidc` |
| `environment` | `EXCHANGE_ENVIRONMENT` | All |

The provider checks these settings at plan time: an attribute that does not belong to the chosen method, or two certificate sources at once, fails with a message that says what to change. Without `auth_method`, `EXCHANGE_OIDC_*` variables left in the environment are ignored, so an existing certificate configuration keeps working.

The provider never passes secrets on the PowerShell command line. The certificate, its password and the access token reach the bridge scripts through the child process environment.

### Cloud Environments

For sovereign clouds, set the `environment` parameter:

```hcl
provider "msexchangeonline" {
  environment = "gcchigh" # Valid: global (default), gcc, gcchigh, dod, china
  # ... other fields
}
```

Or via env var: `export EXCHANGE_ENVIRONMENT="gcchigh"`

OIDC and managed identities are only supported in the `global` and `gcc` environments for now. Use a certificate in the other clouds.

---

## Production: Separate Read and Write Apps

`terraform plan` only reads; `terraform apply` changes the tenant. When they run in different contexts, give them different apps:

| App | Used by | Permissions |
|---|---|---|
| `terraform-msexchangeonline-read` | `terraform plan` on pull requests, scheduled drift detection | `Exchange.ManageAsApp` + the **View-Only Organization Management** role group, assigned like Option A (`New-ServicePrincipal`, then `Add-RoleGroupMember`), plus what Read-only app below adds. The **Global Reader** Entra role also works but reads the whole tenant, not only Exchange. |
| `terraform-msexchangeonline` | `terraform apply`, only from the protected branch after approval | `Exchange.ManageAsApp` + the least-privilege role group (Option A) |

A read app cannot plan `msexchangeonline_cross_tenant_partner`: Microsoft Graph requires the Exchange Administrator role even to read it.

### Read-only app

**View-Only Organization Management** (the **View-Only Configuration** and **View-Only Recipients** roles) holds the `Get-` cmdlets the provider runs, except the following. The Exchange RBAC resources have their own requirements: see **Role Management** in step 2.

- `email_address_policy`, `address_list`, `global_address_list` and `offline_address_book`: the built-in role that holds `Get-EmailAddressPolicy` (**E-Mail Address Policies**) or `Get-AddressList`, `Get-GlobalAddressList` and `Get-OfflineAddressBook` (**Address Lists**) also changes them. Give the read app a custom role that keeps only the `Get-` cmdlets: create it as in step 2, and put it in a role group of the read app. For `email_address_policy` it is `$parent = "E-Mail Address Policies"` with `$keep = "Get-EmailAddressPolicy"`. For the address lists it is `$parent = "Address Lists"` with `$keep = "Get-AddressList", "Get-GlobalAddressList", "Get-OfflineAddressBook"`.
- `outbound_spam_filter_policy`: **View-Only Configuration** holds `Get-HostedOutboundSpamFilterPolicy` without `-Identity`, which the provider always passes. The Microsoft Entra role **Security Reader** gives the read access.
- `anti_phish_policy` needs nothing more: `Get-AntiPhishPolicy` and `Get-AntiPhishRule` are in **View-Only Configuration**.

If the read credential leaks from a CI job, the configuration can be read but not changed. With a certificate, keep the write certificate in a secret scoped to the deployment environment (for example a GitHub Actions environment with required reviewers). With OIDC, make the write app trust only that protected environment.

For a single administrator testing on one tenant, one write app is enough.

---

## Runtime tuning

These optional environment variables control how the provider runs PowerShell:

| Variable | Default | Purpose |
|---|---|---|
| `EXCHANGE_SCRIPT_TIMEOUT` | `10m` | Maximum duration of one bridge script run, as a Go duration. |
| `EXCHANGE_MAX_CONCURRENCY` | `4` | Maximum number of PowerShell processes running at once. Lower it if Exchange Online throttles you. |
| `EXCHANGE_BRIDGE_DIR` | unset | Run the bridge scripts from this folder instead of the copy embedded in the provider. For script development only. |
| `EXCHANGE_BRIDGE_MODE` | `persistent` | `persistent` keeps up to `EXCHANGE_MAX_CONCURRENCY` PowerShell processes alive and reuses their Exchange connection. `oneshot` starts a new process, and a new connection, for every operation. Use it only for troubleshooting. |
| `EXCHANGE_WORKER_MAX_REQUESTS` | `200` | Number of operations a persistent PowerShell process serves before it is replaced. |

In persistent mode, a process that hits an error, a timeout or a crash is discarded and the next operation starts a fresh one. With OIDC, a process is also replaced a few minutes before its access token expires, so runs longer than an hour keep working. The processes disconnect from Exchange when Terraform finishes.

---

## Troubleshooting

Connection errors (`AADSTS` codes), certificate, OIDC, role and license problems are covered in the [Troubleshooting guide](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/troubleshooting).
