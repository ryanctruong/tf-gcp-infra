data "google_project" "current" {
  project_id = var.project_id
}

resource "google_storage_bucket_iam_member" "api_runtime_storage_object_viewer_rt_pweb_prod_geoip" {
  bucket = "${var.project_id}-geoip"
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.api_runtime.email}"
}

resource "google_secret_manager_secret_iam_member" "api_runtime_secretmanager_secret_accessor_neon_database_url" {
  project   = var.project_id
  secret_id = "neon-database-url"
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.api_runtime.email}"
}

resource "google_cloud_run_v2_service_iam_member" "website_runtime_run_invoker_personal_website_api" {
  project  = var.project_id
  location = var.region
  name     = "personal-website-api"
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.website_runtime.email}"
}

resource "google_service_account_iam_member" "github_deploy_iam_service_account_user_api_runtime" {
  service_account_id = google_service_account.api_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.github_deploy.email}"
}

resource "google_service_account_iam_member" "github_deploy_iam_service_account_user_website_runtime" {
  service_account_id = google_service_account.website_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.github_deploy.email}"
}

resource "google_service_account_iam_member" "github_actions_iam_workload_identity_user_github_deploy" {
  service_account_id = google_service_account.github_deploy.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/github-actions/attribute.repository/ryanctruong/personal-website"
}

resource "google_artifact_registry_repository_iam_member" "github_deploy_artifactregistry_writer_pweb_images" {
  project    = var.project_id
  location   = var.region
  repository = "pweb-images"
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.github_deploy.email}"
}

resource "google_project_iam_member" "github_deploy_run_developer_project" {
  project = var.project_id
  role    = "roles/run.developer"
  member  = "serviceAccount:${google_service_account.github_deploy.email}"
}
