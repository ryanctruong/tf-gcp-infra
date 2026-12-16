resource "google_service_account_iam_member" "github_deployer" {
  service_account_id = google_service_account.account["deployer"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.current.number}/locations/global/workloadIdentityPools/github-actions/attribute.repository_id/1480137338"
}

resource "google_service_account_iam_member" "deployer_act_as" {
  for_each           = toset(["client", "api"])
  service_account_id = google_service_account.account[each.key].name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.account["deployer"].email}"
}

resource "google_artifact_registry_repository_iam_member" "deployer_writer" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.images.repository_id
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.account["deployer"].email}"
}

# Terraform creates the initial services and must read their container images.
resource "google_artifact_registry_repository_iam_member" "terraform_reader" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.images.repository_id
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:terraform-apply@${var.project_id}.iam.gserviceaccount.com"
}

resource "google_secret_manager_secret_iam_member" "api_database" {
  project   = var.project_id
  secret_id = var.database_secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.account["api"].email}"
}

resource "google_project_iam_member" "api_read" {
  for_each = toset(["roles/bigquery.jobUser", "roles/run.viewer"])
  project  = var.project_id
  role     = each.key
  member   = "serviceAccount:${google_service_account.account["api"].email}"
}

resource "google_bigquery_dataset_iam_member" "api_data" {
  for_each   = var.data_datasets
  project    = var.project_id
  dataset_id = each.key
  role       = "roles/bigquery.dataViewer"
  member     = "serviceAccount:${google_service_account.account["api"].email}"
}

resource "google_cloud_run_v2_service_iam_member" "client_api_invoker" {
  count    = var.deploy_services ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.api[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.account["client"].email}"
}

resource "google_cloud_run_v2_service_iam_member" "deployer_api_smoke" {
  count    = var.deploy_services ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.api[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.account["deployer"].email}"
}

# Updating existing application services does not need project-wide Run Developer.
resource "google_cloud_run_v2_service_iam_member" "deployer_release" {
  for_each = var.deploy_services ? toset(["client", "api"]) : toset([])
  project  = var.project_id
  location = var.region
  name     = each.key == "client" ? google_cloud_run_v2_service.client[0].name : google_cloud_run_v2_service.api[0].name
  role     = "roles/run.developer"
  member   = "serviceAccount:${google_service_account.account["deployer"].email}"
}

resource "google_cloud_run_v2_service_iam_member" "iap_client_invoker" {
  count    = var.deploy_services ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.client[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_project_service_identity.iap.email}"
}

resource "google_iap_web_cloud_run_service_iam_member" "dashboard_user" {
  for_each               = var.deploy_services ? var.iap_members : toset([])
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.client[0].name
  role                   = "roles/iap.httpsResourceAccessor"
  member                 = each.value
}
