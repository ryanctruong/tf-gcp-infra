resource "google_cloud_run_v2_service" "personal_website" {
  client               = "gcloud"
  client_version       = "591.0.0"
  default_uri_disabled = false
  deletion_policy      = "DELETE"
  deletion_protection  = true
  iap_enabled          = false
  ingress              = "INGRESS_TRAFFIC_ALL"
  invoker_iam_disabled = true
  launch_stage         = "GA"
  location             = var.region
  name                 = "personal-website"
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
    max_instance_request_concurrency = 80
    revision                         = "personal-website-00074-ber"
    service_account                  = google_service_account.website_runtime.email
    session_affinity                 = false
    timeout                          = "300s"
    containers {
      image            = "us-central1-docker.pkg.dev/${var.project_id}/pweb-images/personal-website:c1caaf0288495280bc095e65ea73e36b5c9626a3-46794258059-1"
      sandbox_launcher = false
      env {
        name  = "API_BASE_URL"
        value = "https://${google_cloud_run_v2_service.personal_website_api.name}-${data.google_project.current.number}.${google_cloud_run_v2_service.personal_website_api.location}.run.app/"
      }
      env {
        name  = "TRUST_CLOUDFLARE"
        value = "1"
      }
      env {
        name  = "TRUST_PROXY_HOPS"
        value = "1"
      }
      ports {
        container_port = 8080
        name           = "http1"
      }
      resources {
        cpu_idle = true
        limits = {
          cpu    = "1000m"
          memory = "512Mi"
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
    }
    scaling {
      concurrency_utilization = 0
      cpu_utilization         = 0
      max_instance_count      = 20
      min_instance_count      = 0
    }
  }
  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }
  traffic {
    percent  = 0
    revision = "personal-website-00074-ber"
    tag      = "smoke"
    type     = "TRAFFIC_TARGET_ALLOCATION_TYPE_REVISION"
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

resource "google_cloud_run_v2_service" "personal_website_api" {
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
  name                 = "personal-website-api"
  project              = var.project_id
  ssh_enabled          = false
  scaling {
    manual_instance_count = 0
    max_instance_count    = 20
    min_instance_count    = 0
  }
  template {
    execution_environment            = "EXECUTION_ENVIRONMENT_GEN2"
    gpu_zonal_redundancy_disabled    = false
    health_check_disabled            = false
    max_instance_request_concurrency = 80
    revision                         = "personal-website-api-00026-bej"
    service_account                  = google_service_account.api_runtime.email
    session_affinity                 = false
    timeout                          = "300s"
    containers {
      image            = "us-central1-docker.pkg.dev/${var.project_id}/pweb-images/personal-website-api:c1caaf0288495280bc095e65ea73e36b5c9626a3-46794258048-1"
      sandbox_launcher = false
      env {
        name = "DATABASE_URL"
        value_source {
          secret_key_ref {
            secret  = "neon-database-url"
            version = "1"
          }
        }
      }
      env {
        name  = "GEOIP_DATABASE_PATH"
        value = "/geoip/dbip-city-lite-2026-11.mmdb"
      }
      env {
        name  = "TRUST_VISITOR_PROXY"
        value = "1"
      }
      ports {
        container_port = 8080
        name           = "http1"
      }
      resources {
        cpu_idle = true
        limits = {
          cpu    = "1000m"
          memory = "512Mi"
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
        mount_path = "/geoip"
        name       = "cloud-storage-bay-xen"
      }
    }
    scaling {
      concurrency_utilization = 0
      cpu_utilization         = 0
      max_instance_count      = 20
      min_instance_count      = 0
    }
    volumes {
      name = "cloud-storage-bay-xen"
      gcs {
        bucket    = "${var.project_id}-geoip"
        read_only = true
      }
    }
  }
  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }
  traffic {
    percent  = 0
    revision = "personal-website-api-00026-bej"
    tag      = "smoke"
    type     = "TRAFFIC_TARGET_ALLOCATION_TYPE_REVISION"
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
