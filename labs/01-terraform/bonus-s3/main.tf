terraform {
  required_version = "~> 1.13.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

provider "aws" {
  region                      = "eu-west-3"
  access_key                  = "hopla-local"
  secret_key                  = "hopla-local"
  skip_credentials_validation = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  s3_use_path_style           = true

  endpoints {
    s3 = "http://127.0.0.1:5000"
  }
}

resource "aws_s3_bucket" "catalogue" {
  bucket = "hopla-catalogue-tp"
}
