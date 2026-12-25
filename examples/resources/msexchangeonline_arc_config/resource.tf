# Trust the ARC seals of a mail security service that modifies messages in transit.
resource "msexchangeonline_arc_config" "this" {
  trusted_sealers = ["sealer.contoso.example"]
}
