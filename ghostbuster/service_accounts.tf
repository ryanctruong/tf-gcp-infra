resource "google_service_account" "ghostbuster_scheduler" {
  project      = var.project_id
  account_id   = "ghostbuster-scheduler"
  display_name = "Ghostbuster watch renewal"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "ghostbuster_deployer" {
  project      = var.project_id
  account_id   = "ghostbuster-deployer"
  display_name = "Ghostbuster GitHub deployer"
  disabled     = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "ghostbuster_push" {
  project      = var.project_id
  account_id   = "ghostbuster-push"
  display_name = "Ghostbuster Pub/Sub caller"
  disabled     = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "ghostbuster_runtime" {
  project      = var.project_id
  account_id   = "ghostbuster-runtime"
  display_name = "Ghostbuster Cloud Run runtime"
  disabled     = false

  lifecycle {
    prevent_destroy = true
  }
}
