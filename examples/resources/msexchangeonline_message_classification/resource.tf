resource "msexchangeonline_message_classification" "confidential" {
  name                  = "Confidential"
  display_name          = "Confidential"
  sender_description    = "Internal use only. Do not forward outside the company."
  recipient_description = "This message is confidential."
  display_precedence    = "High"
}
