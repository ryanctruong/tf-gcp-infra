variable "project_id" { type = string }
variable "region" { type = string }
variable "deploy_services" {
  description = "Enable after pushing both application images and confirming the shared database secret is ready."
  type        = bool
  default     = false
}
variable "client_image" {
  type     = string
  default  = null
  nullable = true
}
variable "api_image" {
  type     = string
  default  = null
  nullable = true
}
variable "iap_members" {
  description = "Google accounts permitted to open the dashboard."
  type        = set(string)
  validation {
    condition     = length(var.iap_members) > 0 && alltrue([for member in var.iap_members : can(regex("^(user|group):[^@ ]+@[^@ ]+$", member))])
    error_message = "Provide at least one explicit user:email or group:email; public principals are forbidden."
  }
}
variable "billing_table" { type = string }
variable "inference_logs_view" { type = string }
variable "data_datasets" {
  description = "Existing BigQuery datasets read by the dashboard; all must be in project_id."
  type        = set(string)
  default     = ["billing_export", "inference_logs"]
}
variable "cloud_run_regions" {
  type    = list(string)
  default = ["us-central1"]
}
variable "database_secret_id" {
  description = "Existing database URL secret shared with the other applications."
  type        = string
  default     = "neon-database-url"
}
variable "database_secret_version" {
  description = "Enabled shared database URL secret version, matching Ghostbuster rotation behavior."
  type        = string
  default     = "latest"
}
