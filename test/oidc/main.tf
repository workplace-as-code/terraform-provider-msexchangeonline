# Read-only check of OIDC authentication, run by .github/workflows/oidc.yml.
# The plan reads data sources, then terraform query lists several types at
# once, so several PowerShell processes each connect with the access token.
# Nothing is created or changed in the tenant.
terraform {
  required_providers {
    msexchangeonline = {
      source = "workplace-as-code/msexchangeonline"
    }
  }
}

# Authentication comes from the EXCHANGE_* environment variables of the job.
provider "msexchangeonline" {}

data "msexchangeonline_organization_config" "this" {}

data "msexchangeonline_accepted_domains" "all" {}

# A read must not need New-AntiPhishPolicy, which a read-only app does not hold.
data "msexchangeonline_anti_phish_policy" "default" {
  name = "Office365 AntiPhish Default"
}

# Get-HostedOutboundSpamFilterPolicy has no -Identity in View-Only Configuration:
# the read app holds the Microsoft Entra role Security Reader for this read.
data "msexchangeonline_outbound_spam_filter_policy" "default" {
  name = "Default"
}

# Get-EmailAddressPolicy is only in the E-Mail Address Policies role, which also
# writes: the read app holds a custom role that keeps only that cmdlet.
data "msexchangeonline_email_address_policy" "default" {
  name = "Default Policy"
}

output "accepted_domain_count" {
  value = length(data.msexchangeonline_accepted_domains.all.domains)
}
