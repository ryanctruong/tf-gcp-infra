data "google_project" "current" {
  project_id = var.project_id
}

resource "google_cloud_run_v2_service_iam_member" "scheduler_invoker" {
  project  = var.project_id
  location = var.region
  name     = "ghostbuster"
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.ghostbuster_scheduler.email}"
}

resource "google_cloud_run_v2_service_iam_member" "ghostbuster_push_run_invoker_ghostbuster" {
  project  = var.project_id
  location = var.region
  name     = "ghostbuster"
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.ghostbuster_push.email}"
}

resource "google_service_account_iam_member" "github_actions_iam_workload_identity_user_ghostbuster_deployer" {
  service_account_id = google_service_account.ghostbuster_deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/github-actions/attribute.repository_id/1483974126"
}

resource "google_artifact_registry_repository_iam_member" "ghostbuster_deployer_artifactregistry_writer_ghostbuster_images" {
  project    = var.project_id
  location   = var.region
  repository = "ghostbuster-images"
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.ghostbuster_deployer.email}"
}

resource "google_service_account_iam_member" "ghostbuster_deployer_iam_service_account_user_ghostbuster_runtime" {
  service_account_id = google_service_account.ghostbuster_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.ghostbuster_deployer.email}"
}

resource "google_secret_manager_secret_iam_member" "ghostbuster_runtime_secretmanager_secret_accessor_ghostbuster_google_user_credentials" {
  project   = var.project_id
  secret_id = "ghostbuster-google-user-credentials"
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.ghostbuster_runtime.email}"
}

resource "google_secret_manager_secret_iam_member" "ghostbuster_runtime_secretmanager_secret_accessor_neon_database_url" {
  project   = var.project_id
  secret_id = "neon-database-url"
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.ghostbuster_runtime.email}"
}

resource "google_project_iam_member" "ghostbuster_runtime_aiplatform_user_project" {
  project = var.project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.ghostbuster_runtime.email}"
}

resource "google_project_iam_member" "ghostbuster_deployer_run_developer_project" {
  project = var.project_id
  role    = "roles/run.developer"
  member  = "serviceAccount:${google_service_account.ghostbuster_deployer.email}"
}
