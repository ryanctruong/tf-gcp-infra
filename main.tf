module "ghostbuster" {
  source = "./ghostbuster"

  project_id      = var.project_id
  region          = var.region
  spreadsheet_id  = var.ghostbuster_spreadsheet_id
  email_blocklist = var.ghostbuster_email_blocklist
}

module "personal_website" {
  source = "./personal_website"

  project_id = var.project_id
  region     = var.region
}

module "control_tower" {
  source              = "./control_tower"
  project_id          = var.project_id
  region              = var.region
  deploy_services     = var.control_tower_deploy_services
  client_image        = var.control_tower_client_image
  api_image           = var.control_tower_api_image
  iap_members         = var.control_tower_iap_members
  billing_table       = "gcp_billing_export_v1_013D8A_F3C0C2_498D97"
  inference_logs_view = "${var.project_id}.inference_logs._AllLogs"
}
