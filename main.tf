module "ghostbuster" {
  source = "./ghostbuster"

  project_id     = var.project_id
  region         = var.region
  spreadsheet_id = var.ghostbuster_spreadsheet_id
}

module "personal_website" {
  source = "./personal_website"

  project_id = var.project_id
  region     = var.region
}
