data "google_project" "current" {
  project_id = var.project_id
}

resource "google_project_service" "required" {
  for_each = toset([
    "run.googleapis.com", "artifactregistry.googleapis.com", "secretmanager.googleapis.com",
    "iap.googleapis.com", "iam.googleapis.com", "iamcredentials.googleapis.com",
    "sts.googleapis.com", "bigquery.googleapis.com",
  ])
  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

resource "google_project_service_identity" "iap" {
  provider   = google-beta
  project    = var.project_id
  service    = "iap.googleapis.com"
  depends_on = [google_project_service.required]
}

resource "google_artifact_registry_repository" "images" {
  project       = var.project_id
  location      = var.region
  repository_id = "control-tower-images"
  format        = "DOCKER"
  description   = "Control Tower client and API images"
  depends_on    = [google_project_service.required]
  lifecycle { prevent_destroy = true }
}

# The dedicated secret was created during bootstrap. Stop managing it without
# deleting it; the API now reads the existing shared Neon secret.
removed {
  from = google_secret_manager_secret.database
  lifecycle {
    destroy = false
  }
}

# Reuse the existing application deployment pool, with an app-specific provider.
# Existing website/Ghostbuster providers are managed separately and unchanged.
resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
  workload_identity_pool_id          = "github-actions"
  workload_identity_pool_provider_id = "control-tower"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }
  # Numeric IDs protect against repository/owner name reuse. Only main-branch
  # pushes or manual workflows in this application repository can deploy.
  attribute_condition = "assertion.repository_id == '1480137338' && assertion.repository_owner_id == '353524967' && assertion.ref == 'refs/heads/main' && (assertion.event_name == 'push' || assertion.event_name == 'workflow_dispatch')"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
  depends_on = [google_project_service.required]
}
