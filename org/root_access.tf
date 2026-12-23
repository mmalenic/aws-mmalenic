# Configures centralised root access for member accounts, as accounts created in the organization
# get no root user credentials of their own.

resource "aws_iam_organizations_features" "this" {
  enabled_features = ["RootCredentialsManagement", "RootSessions"]

  depends_on = [aws_organizations_organization.this]
}
