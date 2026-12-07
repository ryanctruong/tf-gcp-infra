terraform {
  backend "gcs" {
    bucket = "rt-pweb-prod-tfstate-bucket"
    prefix = "terraform/rt-pweb-prod"
  }
}