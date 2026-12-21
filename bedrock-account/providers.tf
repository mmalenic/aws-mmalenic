# Account providers.

provider "aws" {
  region              = var.region
  profile             = var.aws_profile
  allowed_account_ids = [var.management_account_id]

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Project   = "aws-mmalenic"
    }
  }
}

data "aws_organizations_organization" "this" {}

locals {
  bedrock_account_id = one([
    for account in data.aws_organizations_organization.this.accounts : account.id
    if account.name == var.bedrock_account_name
  ])
}

provider "aws" {
  alias               = "bedrock"
  region              = var.region
  profile             = var.aws_profile
  allowed_account_ids = [local.bedrock_account_id]

  assume_role {
    role_arn     = "arn:aws:iam::${local.bedrock_account_id}:role/OrganizationAccountAccessRole"
    session_name = "terraform"
  }

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Project   = "aws-mmalenic"
    }
  }
}
