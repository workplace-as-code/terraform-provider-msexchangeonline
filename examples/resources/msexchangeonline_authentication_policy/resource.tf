# Block Basic authentication everywhere except IMAP, for a legacy application.
resource "msexchangeonline_authentication_policy" "legacy_imap" {
  name                  = "Allow Basic IMAP"
  allow_basic_auth_imap = true
}

# Make a policy the default of the organization: it applies to every user without a policy.
resource "msexchangeonline_authentication_policy" "block_basic" {
  name = "Block Basic authentication"
}

resource "msexchangeonline_organization_config" "this" {
  default_authentication_policy = msexchangeonline_authentication_policy.block_basic.name
}
