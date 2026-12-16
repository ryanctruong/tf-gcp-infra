variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  description = "Default Google Cloud region"
  type        = string
}

variable "spreadsheet_id" {
  description = "Private spreadsheet identifier used by Ghostbuster"
  type        = string
  sensitive   = true
}

variable "email_blocklist" {
  description = "Blocked senders, matching the application's EMAIL_BLOCKLIST setting."
  type        = string
  sensitive   = true
  nullable    = false
  validation {
    condition     = length(trimspace(var.email_blocklist)) > 0
    error_message = "Provide the existing blocklist explicitly; an empty CI input must not clear it."
  }
}
