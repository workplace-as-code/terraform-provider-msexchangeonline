data "msexchangeonline_authentication_policy" "block_basic" {
  name = "Block Basic authentication"
}

output "imap_allowed" {
  description = "Whether the policy allows Basic authentication for IMAP."
  value       = data.msexchangeonline_authentication_policy.block_basic.allow_basic_auth_imap
}
