# Configures the AWS organization.

resource "aws_organizations_organization" "this" {
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]

  lifecycle {
    prevent_destroy = true
    # If an AWS service activates something like trusted access don't let terraform disable it.
    ignore_changes = [aws_service_access_principals]
  }
}

resource "aws_organizations_account" "bedrock" {
  name                       = var.bedrock_account_name
  email                      = var.bedrock_account_email
  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "ALLOW"

  close_on_deletion = false
  depends_on        = [aws_organizations_organization.this]

  lifecycle {
    prevent_destroy = true
    # If these change it would recreate the organization so they should be ignored.
    ignore_changes = [role_name, iam_user_access_to_billing]
  }
}
