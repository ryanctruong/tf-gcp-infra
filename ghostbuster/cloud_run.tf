resource "google_cloud_run_v2_service" "ghostbuster" {
  client               = "gcloud"
  client_version       = "591.0.0"
  default_uri_disabled = false
  deletion_policy      = "DELETE"
  deletion_protection  = true
  iap_enabled          = false
  ingress              = "INGRESS_TRAFFIC_ALL"
  invoker_iam_disabled = false
  launch_stage         = "GA"
  location             = var.region
  name                 = "ghostbuster"
  project              = var.project_id
  ssh_enabled          = false
  scaling {
    manual_instance_count = 0
    max_instance_count    = 20
    min_instance_count    = 0
  }
  template {
    gpu_zonal_redundancy_disabled    = false
    health_check_disabled            = false
    max_instance_request_concurrency = 1
    service_account                  = google_service_account.ghostbuster_runtime.email
    session_affinity                 = false
    timeout                          = "600s"
    containers {
      image            = "us-central1-docker.pkg.dev/${var.project_id}/ghostbuster-images/ghostbuster:535f9557ec8df8e8722b677050ea8aa3f2041cbe-47731599066-1"
      sandbox_launcher = false
      env {
        name = "DATABASE_URL"
        value_source {
          secret_key_ref {
            secret  = "neon-database-url"
            version = "latest"
          }
        }
      }
      env {
        name  = "EMAIL_BLOCKLIST"
        value = var.email_blocklist
      }
      env {
        name  = "GMAIL_CREDENTIALS_FILE"
        value = "/secrets/gmail/credentials.json"
      }
      env {
        name  = "GOOGLE_CLOUD_LOCATION"
        value = "us"
      }
      env {
        name  = "GOOGLE_CLOUD_PROJECT"
        value = var.project_id
      }
      env {
        name  = "SPREADSHEET_ID"
        value = var.spreadsheet_id
      }
      ports {
        container_port = 8080
        name           = "http1"
      }
      resources {
        cpu_idle = true
        limits = {
          cpu    = "1000m"
          memory = "1Gi"
        }
        startup_cpu_boost = true
      }
      startup_probe {
        failure_threshold     = 1
        initial_delay_seconds = 0
        period_seconds        = 240
        timeout_seconds       = 240
        tcp_socket {
          port = 8080
        }
      }
      volume_mounts {
        mount_path = "/secrets/gmail"
        name       = "ghostbuster-google-user-credentials-tur-sin"
      }
    }
    scaling {
      concurrency_utilization = 0
      cpu_utilization         = 0
      max_instance_count      = 1
      min_instance_count      = 0
    }
    volumes {
      name = "ghostbuster-google-user-credentials-daz-hil"
      secret {
        default_mode = 0
        secret       = "ghostbuster-google-user-credentials"
        items {
          mode    = 0
          path    = "credentials.json"
          version = "3"
        }
      }
    }
    volumes {
      name = "ghostbuster-google-user-credentials-tur-sin"
      secret {
        default_mode = 0
        secret       = "ghostbuster-google-user-credentials"
        items {
          mode    = 0
          path    = "credentials.json"
          version = "3"
        }
      }
    }
  }
  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }
  lifecycle {
    prevent_destroy = true
    # GitHub deployments own image releases, revision names, and traffic routing.
    ignore_changes = [
      client,
      client_version,
      template[0].containers[0].image,
      template[0].revision,
      traffic,
    ]
  }
}
