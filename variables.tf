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