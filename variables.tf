variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  description = "Default Google Cloud region"
  type        = string
  default     = "us-central1"
}
variable "ghostbuster_spreadsheet_id" {
  description = "Private spreadsheet identifier used by Ghostbuster"
  type        = string
  sensitive   = true
}
variable "control_tower_deploy_services" {
  description = "Create Control Tower services and their deployment permissions."
  type        = bool
  default     = true
}
variable "control_tower_client_image" {
  description = "Optional initial client image override; otherwise use the published bootstrap digest."
  type        = string
  default     = null
}
variable "control_tower_api_image" {
  description = "Optional initial API image override; otherwise use the published bootstrap digest."
  type        = string
  default     = null
}
variable "control_tower_iap_members" {
  description = "Accounts permitted to access the dashboard; supply through ignored tfvars or CI configuration."
  type        = set(string)
}

variable "ghostbuster_email_blocklist" {
  description = "Ghostbuster EMAIL_BLOCKLIST; supply through ignored tfvars or CI."
  type        = string
  sensitive   = true
  nullable    = false
}
