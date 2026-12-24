terraform {
  required_version = ">= 1.10"

  backend "s3" {
    key          = "org/terraform.tfstate"
    region       = "ap-southeast-2"
    profile      = "mmalenic_admin"
    use_lockfile = true
    encrypt      = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}
