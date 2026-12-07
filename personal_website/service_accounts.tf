resource "google_service_account" "github_deploy" {
  project    = var.project_id
  account_id = "github-deploy"
  disabled   = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "api_runtime" {
  project    = var.project_id
  account_id = "api-runtime"
  disabled   = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "website_runtime" {
  project    = var.project_id
  account_id = "website-runtime"
  disabled   = false

  lifecycle {
    prevent_destroy = true
  }
}
