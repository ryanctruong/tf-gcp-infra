# Administrator-managed CI identities. This state is separate from app infrastructure.
terraform {
  required_version = ">= 1.17.3, < 2.0.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12.0"
    }
  }
  backend "gcs" {
    bucket = "rt-pweb-prod-tfstate-bucket"
    prefix = "bootstrap/github-actions"
  }
}

provider "google" {
  project = "rt-pweb-prod"
}

locals {
  project = "rt-pweb-prod"
  read_permissions = [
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
  project                   = local.project
  workload_identity_pool_id = "terraform-github"
  display_name              = "Terraform GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = local.project
  workload_identity_pool_id          = google_iam_workload_identity_pool.terraform.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }
  # Numeric repository and owner IDs prevent name reuse. Trust only this workflow.
  attribute_condition = "assertion.repository_id == '1486445107' && assertion.repository_owner_id == '353524967' && assertion.workflow_ref == 'ryanctruong/tf-gcp-infra/.github/workflows/terraform.yml@' + assertion.ref && (assertion.event_name == 'pull_request' || (assertion.event_name == 'push' && assertion.ref == 'refs/heads/main'))"
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "ci" {
  for_each     = toset(["plan", "apply"])
  project      = local.project
  account_id   = "terraform-${each.key}"
  display_name = "Terraform ${each.key} (GitHub Actions)"
}

resource "google_project_iam_custom_role" "ci" {
  for_each    = google_service_account.ci
  project     = local.project
  role_id     = each.key == "plan" ? "terraformPlan" : "terraformApply"
  title       = "Terraform ${each.key}"
  description = "Permissions for infrastructure managed by tf-gcp-infra"
  permissions = each.key == "plan" ? local.read_permissions : concat(local.read_permissions, local.write_permissions)
}

resource "google_project_iam_member" "ci" {
  for_each = google_service_account.ci
  project  = local.project
  role     = google_project_iam_custom_role.ci[each.key].name
  member   = "serviceAccount:${each.value.email}"
}

resource "google_service_account_iam_member" "plan_identity" {
  service_account_id = google_service_account.ci["plan"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.terraform.name}/subject/repo:ryanctruong@353524967/tf-gcp-infra@1486445107:pull_request"
}

resource "google_service_account_iam_member" "apply_identity" {
  service_account_id = google_service_account.ci["apply"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.terraform.name}/subject/repo:ryanctruong@353524967/tf-gcp-infra@1486445107:ref:refs/heads/main"
}

# GCS locking needs object writes even for plans. Limit both identities to the app
# state prefix, excluding the administrator-managed bootstrap state.
resource "google_storage_bucket_iam_member" "state" {
  for_each = google_service_account.ci
  bucket   = "rt-pweb-prod-tfstate-bucket"
  role     = each.key == "plan" ? "roles/storage.objectViewer" : "roles/storage.objectAdmin"
  member   = "serviceAccount:${each.value.email}"
  condition {
    title       = "app-terraform-state"
    description = "Read/write app state and locks, excluding bootstrap state"
    expression  = "resource.name.startsWith('projects/_/buckets/rt-pweb-prod-tfstate-bucket/objects/terraform/rt-pweb-prod/')"
  }
}

# Listing is a bucket-level permission and cannot use an object-prefix condition.
resource "google_project_iam_custom_role" "state_list" {
  project     = local.project
  role_id     = "terraformStateList"
  title       = "Terraform state listing"
  permissions = ["storage.objects.list"]
}

resource "google_storage_bucket_iam_member" "state_list" {
  for_each = google_service_account.ci
  bucket   = "rt-pweb-prod-tfstate-bucket"
  role     = google_project_iam_custom_role.state_list.name
  member   = "serviceAccount:${each.value.email}"
}

resource "google_storage_bucket_iam_member" "plan_lock" {
  bucket = "rt-pweb-prod-tfstate-bucket"
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.ci["plan"].email}"
  condition {
    title      = "app-terraform-plan-lock"
    expression = "resource.name == 'projects/_/buckets/rt-pweb-prod-tfstate-bucket/objects/terraform/rt-pweb-prod/default.tflock'"
  }
}
