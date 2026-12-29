terraform {
  required_version = ">= 1.10"
  required_providers {
    b2 = {
      source  = "Backblaze/b2"
      version = "~> 0.15.0"
    }
  }

  backend "s3" {
    bucket    = "terraform-state-km"
    key       = "terraform-state/backblaze"
    region    = "eu-central-003"
    endpoints = { s3 = "https://s3.eu-central-003.backblazeb2.com" }

    # b2 is not aws, so skip the aws-only checks
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}

provider "b2" {}
