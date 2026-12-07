terraform {
  backend "gcs" {
    bucket = "${var.project_id}-tfstate-bucket"
    prefix = "terraform/${var.project_id}"
  }
}