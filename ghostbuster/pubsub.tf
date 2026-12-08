resource "google_pubsub_topic" "ghostbuster_gmail" {
  deletion_policy = "DELETE"
  name            = "ghostbuster-gmail"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_pubsub_subscription" "ghostbuster_gmail_push" {
  ack_deadline_seconds         = 600
  deletion_policy              = "DELETE"
  enable_exactly_once_delivery = false
  enable_message_ordering      = false
  message_retention_duration   = "604800s"
  name                         = "ghostbuster-gmail-push"
  project                      = var.project_id
  retain_acked_messages        = false
  topic                        = google_pubsub_topic.ghostbuster_gmail.id
  expiration_policy {
    ttl = "2678400s"
  }
  push_config {
    push_endpoint = "${trimsuffix(google_cloud_run_v2_service.ghostbuster.uri, "/")}/api/process-mail"
    oidc_token {
      audience              = trimsuffix(google_cloud_run_v2_service.ghostbuster.uri, "/")
      service_account_email = google_service_account.ghostbuster_push.email
    }
  }
  retry_policy {
    maximum_backoff = "600s"
    minimum_backoff = "10s"
  }
  lifecycle {
    prevent_destroy = true
  }
}
