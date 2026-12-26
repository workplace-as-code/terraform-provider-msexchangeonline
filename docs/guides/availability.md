---
page_title: "Resources and Availability"
subcategory: "Guides"
---

# Resources and Availability

This guide lists every resource of the provider and the license it needs. Every resource is covered by the integration tests against a real tenant, except the ones marked otherwise.

Exchange Server is managed by a separate provider, [workplace-as-code/msexchangeserver](https://registry.terraform.io/providers/workplace-as-code/msexchangeserver/latest).

See the [Authentication guide](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/authentication) to set up the app registration.

## Mail flow

| Resource | Notes |
|---|---|
| [`msexchangeonline_transport_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/transport_rule) | Mail flow rules |
| [`msexchangeonline_message_classification`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/message_classification) | Default version only, no localized versions |
| [`msexchangeonline_remote_domain`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/remote_domain) | Auto-reply, auto-forward and formatting per external domain |
| [`msexchangeonline_accepted_domain`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/accepted_domain) | Adopts a domain added in the Microsoft 365 admin center; destroying only removes it from state |
| [`msexchangeonline_inbound_connector`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/inbound_connector) |  |
| [`msexchangeonline_outbound_connector`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/outbound_connector) |  |
| [`msexchangeonline_transport_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/transport_config) | Singleton: SMTP AUTH, reply-all storm protection, ... |
| [`msexchangeonline_arc_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/arc_config) | Singleton: the trusted ARC sealers |
| [`msexchangeonline_dkim_signing_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/dkim_signing_config) | Needs a custom domain and its DNS records (not covered by the integration tests) |
| [`msexchangeonline_journal_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/journal_rule) | Needs `journaling_report_ndr_to` on `msexchangeonline_transport_config` first |

## Anti-spam, anti-malware and anti-phishing (Exchange Online Protection)

| Resource | Notes |
|---|---|
| [`msexchangeonline_hosted_connection_filter_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/hosted_connection_filter_policy) | Singleton: IP allow and block lists |
| [`msexchangeonline_tenant_allow_block_list_item`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/tenant_allow_block_list_item) | Blocked or allowed senders, URLs, file hashes, IP addresses |
| [`msexchangeonline_tenant_allow_block_list_spoof_item`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/tenant_allow_block_list_spoof_item) | Spoofed senders. |
| [`msexchangeonline_hosted_content_filter_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/hosted_content_filter_policy) | Inbound spam filter |
| [`msexchangeonline_hosted_content_filter_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/hosted_content_filter_rule) |  |
| [`msexchangeonline_outbound_spam_filter_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/outbound_spam_filter_policy) | Sending limits and automatic forwarding |
| [`msexchangeonline_hosted_outbound_spam_filter_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/hosted_outbound_spam_filter_rule) |  |
| [`msexchangeonline_malware_filter_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/malware_filter_policy) |  |
| [`msexchangeonline_malware_filter_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/malware_filter_rule) |  |
| [`msexchangeonline_anti_phish_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/anti_phish_policy) | Impersonation settings need Defender for Office 365 |
| [`msexchangeonline_anti_phish_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/anti_phish_rule) |  |
| [`msexchangeonline_quarantine_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/quarantine_policy) |  |
| [`msexchangeonline_quarantine_global_settings`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/quarantine_global_settings) | Singleton |
| [`msexchangeonline_report_submission_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/report_submission_policy) | Singleton |
| [`msexchangeonline_external_in_outlook`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/external_in_outlook) | Singleton: the External tag in Outlook |
| [`msexchangeonline_eop_protection_policy_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/eop_protection_policy_rule) | Adopted: who the Exchange Online Protection part of the Standard or Strict preset security policy protects |

New Exchange Online tenants must be customized once before custom policies can be created: an Exchange administrator runs `Enable-OrganizationCustomization`. The provider reports it when it is needed.

## Defender for Office 365 (Plan 1 or 2 license)

| Resource | Notes |
|---|---|
| [`msexchangeonline_safe_links_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/safe_links_policy) | Needs Defender for Office 365 |
| [`msexchangeonline_safe_links_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/safe_links_rule) | Needs Defender for Office 365 |
| [`msexchangeonline_safe_attachment_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/safe_attachment_policy) | Needs Defender for Office 365 |
| [`msexchangeonline_safe_attachment_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/safe_attachment_rule) | Needs Defender for Office 365 |
| [`msexchangeonline_atp_protection_policy_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/atp_protection_policy_rule) | Adopted: who the Defender part of the Standard or Strict preset security policy protects |

## Clients, devices and organization

| Resource | Notes |
|---|---|
| [`msexchangeonline_organization_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/organization_config) | Singleton |
| [`msexchangeonline_owa_mailbox_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/owa_mailbox_policy) | Outlook on the web |
| [`msexchangeonline_mobile_device_mailbox_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/mobile_device_mailbox_policy) | Exchange ActiveSync devices |
| [`msexchangeonline_activesync_organization_settings`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/activesync_organization_settings) | Singleton: default access of mobile devices |
| [`msexchangeonline_activesync_device_access_rule`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/activesync_device_access_rule) | Allow, block or quarantine devices by type, model or OS |
| [`msexchangeonline_email_address_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/email_address_policy) | Microsoft 365 Groups only |
| [`msexchangeonline_retention_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/retention_policy) | Messaging records management |
| [`msexchangeonline_authentication_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/authentication_policy) |  |
| [`msexchangeonline_retention_policy_tag`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/retention_policy_tag) |  |
| [`msexchangeonline_application_access_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/application_access_policy) | Limits the mailboxes a Microsoft Graph app can access |
| [`msexchangeonline_sharing_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/sharing_policy) | Calendar and contact sharing with external domains |
| [`msexchangeonline_organization_relationship`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/organization_relationship) | Free/busy, MailTips and photos with another organization |
| [`msexchangeonline_cross_tenant_partner`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/cross_tenant_partner) | Free/busy, MailTips and calendar sharing with a partner tenant, through Microsoft Graph: needs the Entra role Exchange Administrator (global and gcc only) |
| [`msexchangeonline_mailbox_plan`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/mailbox_plan) | Adopted: size limits of new mailboxes, per license |
| [`msexchangeonline_cas_mailbox_plan`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/cas_mailbox_plan) | Adopted: client protocols of new mailboxes, per license |
| [`msexchangeonline_admin_audit_log_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/admin_audit_log_config) | Singleton: unified audit log on or off |
| [`msexchangeonline_address_list`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/address_list) | Address book segmentation: filtered list of recipients |
| [`msexchangeonline_global_address_list`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/global_address_list) | Custom GAL of an address book policy |
| [`msexchangeonline_offline_address_book`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/offline_address_book) | Offline address book of an address book policy |
| [`msexchangeonline_address_book_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/address_book_policy) | Assigning it to mailboxes is not managed |

## Message encryption (Microsoft Purview)

| Resource | Notes |
|---|---|
| [`msexchangeonline_smime_config`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/smime_config) | Singleton: S/MIME settings of Outlook on the web; the CA certificate store is not managed |
| [`msexchangeonline_irm_configuration`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/irm_configuration) | Singleton: Microsoft Purview Message Encryption and IRM decryption settings; needs a license with Microsoft Purview Message Encryption, such as Microsoft 365 E3 or E5 |
| [`msexchangeonline_ome_configuration`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/ome_configuration) | Branding templates: the default one is adopted; custom templates need Advanced Message Encryption (Microsoft 365 E5 or the add-on) |

## Exchange RBAC

These resources need the **Role Management** role, which lets the app grant itself any other role: see the [Authentication guide](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/guides/authentication).

| Resource | Notes |
|---|---|
| [`msexchangeonline_management_scope`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/management_scope) | Recipients a role assignment can change, selected by an OPATH filter |
| [`msexchangeonline_role_group`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/role_group) | Custom role groups; members are not managed |
| [`msexchangeonline_management_role`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/management_role) | Custom roles: a built-in role with fewer cmdlets or parameters |
| [`msexchangeonline_management_role_assignment`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/management_role_assignment) | Gives a role to a role group or an application, optionally within a scope |
| [`msexchangeonline_role_assignment_policy`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/role_assignment_policy) | End-user roles; assigning the policy to mailboxes is not managed |
| [`msexchangeonline_service_principal`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/resources/service_principal) | Registers a Microsoft Entra application for RBAC for Applications |

## Data sources

Every resource has a data source of the same name, which reads an object without managing it, except `msexchangeonline_activesync_device_access_rule`, `msexchangeonline_activesync_organization_settings`, `msexchangeonline_admin_audit_log_config`, `msexchangeonline_application_access_policy`, `msexchangeonline_arc_config`, `msexchangeonline_external_in_outlook`, `msexchangeonline_hosted_connection_filter_policy`, `msexchangeonline_irm_configuration`, `msexchangeonline_management_role`, `msexchangeonline_management_role_assignment`, `msexchangeonline_smime_config`, `msexchangeonline_tenant_allow_block_list_item` and `msexchangeonline_transport_config`.

These data sources have no resource:

| Data source | Notes |
|---|---|
| [`msexchangeonline_accepted_domains`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/data-sources/accepted_domains) | Every accepted domain of the tenant |
| [`msexchangeonline_mailbox`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/data-sources/mailbox) | One mailbox, read only |
| [`msexchangeonline_management_role`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/data-sources/management_role) | One management role, built-in or custom, read only |
| [`msexchangeonline_onpremises_organization`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/data-sources/onpremises_organization) | Hybrid: the on-premises organization known to Exchange Online |
| [`msexchangeonline_intra_organization_connector`](https://registry.terraform.io/providers/workplace-as-code/msexchangeonline/latest/docs/data-sources/intra_organization_connector) | Hybrid: the OAuth connector to Exchange Server |

## Singletons

Tenant-wide settings (`organization_config`, `transport_config`, `hosted_connection_filter_policy`, `external_in_outlook`, `arc_config`, `smime_config`, `admin_audit_log_config`, `activesync_organization_settings`, `irm_configuration`, `quarantine_global_settings`, `report_submission_policy`) always exist. Creating the resource adopts the current settings, and destroying it only removes it from Terraform state. Only the attributes set in the configuration are managed: the others keep their current value. Use an `import` block to start from the current settings:

```terraform
import {
  to = msexchangeonline_transport_config.this
  id = "default"
}

resource "msexchangeonline_transport_config" "this" {
  smtp_client_authentication_disabled = true
}
```

## Policies and rules

Exchange Online Protection scopes each protection policy with a rule that lists the recipients (or, for outbound spam, the senders) it applies to. A policy is linked to at most one rule.

The policy resources can manage their rule themselves: set a condition such as `recipient_domain_is` on the policy and the provider creates a rule with the same name. Without any condition, the policy has no rule of its own and you scope it with the standalone rule resource:

```terraform
# Policy scoped by its own rule
resource "msexchangeonline_malware_filter_policy" "finance" {
  name                = "Finance"
  enable_file_filter  = true
  recipient_domain_is = ["finance.contoso.com"]
}

# Policy scoped by a standalone rule
resource "msexchangeonline_malware_filter_policy" "executives" {
  name               = "Executives"
  enable_file_filter = true
}

resource "msexchangeonline_malware_filter_rule" "executives" {
  name                  = "Executives"
  malware_filter_policy = msexchangeonline_malware_filter_policy.executives.name
  sent_to_member_of     = ["executives@contoso.com"]
}
```

| Policy | Standalone rule |
|---|---|
| `msexchangeonline_anti_phish_policy` | `msexchangeonline_anti_phish_rule` |
| `msexchangeonline_malware_filter_policy` | `msexchangeonline_malware_filter_rule` |
| `msexchangeonline_hosted_content_filter_policy` | `msexchangeonline_hosted_content_filter_rule` |
| `msexchangeonline_outbound_spam_filter_policy` | `msexchangeonline_hosted_outbound_spam_filter_rule` |
| `msexchangeonline_safe_links_policy` | `msexchangeonline_safe_links_rule` |
| `msexchangeonline_safe_attachment_policy` | `msexchangeonline_safe_attachment_rule` |

When `priority` is omitted, Exchange gives the rule the lowest priority, so adding a rule never reorders the existing ones.
