resource "google_cloud_run_v2_service" "api" {
  count                = var.deploy_services ? 1 : 0
  project              = var.project_id
  location             = var.region
  name                 = "control-tower-api"
  deletion_protection  = true
  ingress              = "INGRESS_TRAFFIC_ALL"
  invoker_iam_disabled = false
  iap_enabled          = false
  template {
    service_account = google_service_account.account["api"].email
    timeout         = "300s"
    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }
    containers {
      image = coalesce(var.api_image, "${var.region}-docker.pkg.dev/${var.project_id}/control-tower-images/api@sha256:3412a5fea11295c79e152af6f7591807c37a1058a85bebdcd5d0a37668a68662")
      ports { container_port = 8080 }
      resources {
        limits   = { cpu = "1000m", memory = "512Mi" }
        cpu_idle = true
      }
      env {
        name = "DATABASE_URL"
        value_source {
          secret_key_ref {
            secret  = var.database_secret_id
            version = var.database_secret_version
          }
        }
      }
      dynamic "env" {
        for_each = {
          GCP_PROJECT_ID          = var.project_id
          GCP_BILLING_TABLE       = var.billing_table
          GCP_INFERENCE_LOGS_VIEW = var.inference_logs_view
          GCP_CLOUD_RUN_REGIONS   = join(",", var.cloud_run_regions)
        }
        content {
          name  = env.key
          value = env.value
        }
      }
      startup_probe {
        http_get { path = "/api/health" }
        initial_delay_seconds = 0
        period_seconds        = 5
        timeout_seconds       = 2
        failure_threshold     = 12
      }
    }
  }
  depends_on = [
    google_artifact_registry_repository_iam_member.terraform_reader,
    google_secret_manager_secret_iam_member.api_database,
    google_project_iam_member.api_read,
    google_bigquery_dataset_iam_member.api_data,
  ]
  lifecycle {
    prevent_destroy = true
    ignore_changes  = [client, client_version, template[0].containers[0].image, template[0].revision, traffic]
  }
}

resource "google_cloud_run_v2_service" "client" {
  count                = var.deploy_services ? 1 : 0
  project              = var.project_id
  location             = var.region
  name                 = "control-tower-client"
  deletion_protection  = true
  ingress              = "INGRESS_TRAFFIC_ALL"
  invoker_iam_disabled = false
  iap_enabled          = true
  template {
    service_account = google_service_account.account["client"].email
    timeout         = "300s"
    scaling {
      min_instance_count = 0
      max_instance_count = 3
    }
    containers {
      image = coalesce(var.client_image, "${var.region}-docker.pkg.dev/${var.project_id}/control-tower-images/client@sha256:ad94b7ef012cb830dc2c37552356a116563e6c0f62905534ee5c57b68d39781e")
      ports { container_port = 8080 }
      resources {
        limits   = { cpu = "1000m", memory = "512Mi" }
        cpu_idle = true
      }
      env {
        name  = "API_BASE_URL"
        value = google_cloud_run_v2_service.api[0].uri
      }
      env {
        name  = "API_AUTH_MODE"
        value = "google"
      }
      startup_probe {
        http_get { path = "/" }
        initial_delay_seconds = 0
        period_seconds        = 5
        timeout_seconds       = 2
        failure_threshold     = 12
      }
    }
  }
  depends_on = [
    google_artifact_registry_repository_iam_member.terraform_reader,
    google_project_service_identity.iap,
    google_cloud_run_v2_service_iam_member.client_api_invoker,
  ]
  lifecycle {
    prevent_destroy = true
    ignore_changes  = [client, client_version, template[0].containers[0].image, template[0].revision, traffic]
  }
}
