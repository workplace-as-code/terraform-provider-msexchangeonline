data "msexchangeonline_message_classification" "confidential" {
  name = "Confidential"
}

output "precedence" {
  description = "Display precedence of the classification."
  value       = data.msexchangeonline_message_classification.confidential.display_precedence
}
