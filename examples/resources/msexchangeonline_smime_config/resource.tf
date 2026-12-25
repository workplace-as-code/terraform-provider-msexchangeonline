# Sign every outgoing message and block sending when a revocation list is unreachable.
resource "msexchangeonline_smime_config" "this" {
  owa_always_sign        = true
  owa_check_crl_on_send  = true
  owa_signing_algorithms = "800C;8004"
}
