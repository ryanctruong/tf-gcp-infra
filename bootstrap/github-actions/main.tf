# Administrator-managed CI identities. This state is separate from app infrastructure.
terraform {
  required_version = ">= 1.17.3, < 2.0.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12.0"
    }
  }
  # Backend configuration is initialized before input variables are available.
  backend "gcs" {
    bucket = "rt-pweb-prod-tfstate-bucket"
    prefix = "bootstrap/github-actions"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

locals {
  state_bucket = "${var.project_id}-tfstate-bucket"
  state_prefix = "terraform/${var.project_id}"
  read_permissions = [
    "serviceusage.services.get", "serviceusage.services.list", "serviceusage.operations.get",
    "bigquery.datasets.get", "bigquery.datasets.getIamPolicy",
    "iap.webServices.getIamPolicy",

    "resourcemanager.projects.get", "resourcemanager.projects.getIamPolicy",
    "iam.serviceAccounts.get", "iam.serviceAccounts.getIamPolicy", "iam.serviceAccounts.list",
    "run.services.get", "run.services.getIamPolicy", "run.services.list",
    "run.operations.get", "run.operations.list", "run.revisions.get", "run.revisions.list",
    "pubsub.topics.get", "pubsub.topics.getIamPolicy", "pubsub.topics.list",
    "pubsub.subscriptions.get", "pubsub.subscriptions.getIamPolicy", "pubsub.subscriptions.list",
    "storage.buckets.get", "storage.buckets.getIamPolicy",
    "secretmanager.secrets.get", "secretmanager.secrets.getIamPolicy",
    "artifactregistry.repositories.get", "artifactregistry.repositories.getIamPolicy",
  ]
  write_permissions = [
    "serviceusage.services.enable", "serviceusage.services.use",
    "artifactregistry.repositories.create", "artifactregistry.repositories.update", "artifactregistry.repositories.delete",
    "secretmanager.secrets.create", "secretmanager.secrets.update", "secretmanager.secrets.delete",
    "bigquery.datasets.setIamPolicy", "bigquery.datasets.update",
    "iap.webServices.setIamPolicy",

    "resourcemanager.projects.setIamPolicy",
    "iam.serviceAccounts.create", "iam.serviceAccounts.update", "iam.serviceAccounts.delete",
    "iam.serviceAccounts.enable", "iam.serviceAccounts.disable", "iam.serviceAccounts.setIamPolicy",
    "iam.serviceAccounts.actAs",
    "run.services.create", "run.services.update", "run.services.delete", "run.services.setIamPolicy",
    "pubsub.topics.create", "pubsub.topics.update", "pubsub.topics.delete", "pubsub.topics.setIamPolicy",
    "pubsub.topics.attachSubscription",
    "pubsub.subscriptions.create", "pubsub.subscriptions.update", "pubsub.subscriptions.delete",
    "pubsub.subscriptions.setIamPolicy",
    "storage.buckets.create", "storage.buckets.update", "storage.buckets.delete", "storage.buckets.setIamPolicy",
    "secretmanager.secrets.setIamPolicy", "artifactregistry.repositories.setIamPolicy",
  ]
}

resource "google_iam_workload_identity_pool" "terraform" {
  project                   = var.project_id
  workload_identity_pool_id = "terraform-github"
  display_name              = "Terraform GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.terraform.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
    "attribute.job"           = "assertion.event_name == 'pull_request' ? 'plan' : 'apply'"
  }
  # Numeric repository and owner IDs prevent name reuse. Trust only this workflow.
  attribute_condition = "assertion.repository_id == '1486445107' && assertion.repository_owner_id == '353524967' && assertion.workflow_ref == 'ryanctruong/tf-gcp-infra/.github/workflows/terraform.yml@' + assertion.ref && (assertion.event_name == 'pull_request' || (assertion.event_name == 'push' && assertion.ref == 'refs/heads/main'))"
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "ci" {
  for_each     = toset(["plan", "apply"])
  project      = var.project_id
  account_id   = "terraform-${each.key}"
  display_name = "Terraform ${each.key} (GitHub Actions)"
}

resource "google_project_iam_custom_role" "ci" {
  for_each    = google_service_account.ci
  project     = var.project_id
  role_id     = each.key == "plan" ? "terraformPlan" : "terraformApply"
  title       = "Terraform ${each.key}"
  description = "Permissions for infrastructure managed by tf-gcp-infra"
  permissions = each.key == "plan" ? local.read_permissions : concat(local.read_permissions, local.write_permissions)
}

resource "google_project_iam_member" "ci" {
  for_each = google_service_account.ci
  project  = var.project_id
  role     = google_project_iam_custom_role.ci[each.key].name
  member   = "serviceAccount:${each.value.email}"
}

resource "google_service_account_iam_member" "plan_identity" {
  service_account_id = google_service_account.ci["plan"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.terraform.name}/attribute.job/plan"
}

resource "google_service_account_iam_member" "apply_identity" {
  service_account_id = google_service_account.ci["apply"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.terraform.name}/attribute.job/apply"
}

# GCS locking needs object writes even for plans. Limit both identities to the app
# state prefix, excluding the administrator-managed bootstrap state.
resource "google_storage_bucket_iam_member" "state" {
  for_each = google_service_account.ci
  bucket   = local.state_bucket
  role     = each.key == "plan" ? "roles/storage.objectViewer" : "roles/storage.objectAdmin"
  member   = "serviceAccount:${each.value.email}"
  condition {
    title       = "app-terraform-state"
    description = "Read/write app state and locks, excluding bootstrap state"
    expression  = "resource.name.startsWith('projects/_/buckets/${local.state_bucket}/objects/${local.state_prefix}/')"
  }
}

# Listing is a bucket-level permission and cannot use an object-prefix condition.
resource "google_project_iam_custom_role" "state_list" {
  project     = var.project_id
  role_id     = "terraformStateList"
  title       = "Terraform state listing"
  permissions = ["storage.objects.list"]
}

resource "google_storage_bucket_iam_member" "state_list" {
  for_each = google_service_account.ci
  bucket   = local.state_bucket
  role     = google_project_iam_custom_role.state_list.name
  member   = "serviceAccount:${each.value.email}"
}

resource "google_storage_bucket_iam_member" "plan_lock" {
  bucket = local.state_bucket
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.ci["plan"].email}"
  condition {
    title      = "app-terraform-plan-lock"
    expression = "resource.name == 'projects/_/buckets/${local.state_bucket}/objects/${local.state_prefix}/default.tflock'"
  }
}
resource "google_project_iam_member" "foundation_ci" {
  for_each = {
    plan_wif  = { account = "plan", role = "roles/iam.workloadIdentityPoolViewer" }
    apply_wif = { account = "apply", role = "roles/iam.workloadIdentityPoolAdmin" }
  }
  project = var.project_id
  role    = each.value.role
  member  = "serviceAccount:${google_service_account.ci[each.value.account].email}"
}
