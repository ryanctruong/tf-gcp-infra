resource "google_service_account" "account" {
  for_each = {
    client   = "Control Tower frontend runtime"
    api      = "Control Tower API runtime"
    deployer = "Control Tower GitHub deployer"
  }
  project      = var.project_id
  account_id   = "control-tower-${each.key}"
  display_name = each.value
  depends_on   = [google_project_service.required]
  lifecycle { prevent_destroy = true }
}
