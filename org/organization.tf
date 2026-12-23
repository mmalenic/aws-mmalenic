# Configures the AWS organization.

resource "aws_organizations_organization" "this" {
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]

  # Services with trusted access.
  aws_service_access_principals = ["iam.amazonaws.com", "sso.amazonaws.com"]

  lifecycle {
    prevent_destroy = true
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
