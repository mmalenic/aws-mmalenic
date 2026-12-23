# The IAM Identity Center that allows one sign-in, and an access portal that lists accounts. AWS has
# no API to turn it on for an organization so that's manual step.

data "aws_ssoadmin_instances" "this" {}

locals {
  sso_instance_arn  = one(data.aws_ssoadmin_instances.this.arns)
  identity_store_id = one(data.aws_ssoadmin_instances.this.identity_store_ids)
  identity_center   = local.sso_instance_arn != null && var.identity_center_user != null

  permission_sets = local.identity_center ? {
    AdministratorAccess = {
      description      = "Full access to the account."
      session_duration = "PT1H"
    }
    BedrockInference = {
      description      = "Call Amazon Bedrock models only, for coding agents."
      session_duration = "PT8H"
    }
  } : {}

  account_assignments = local.identity_center ? {
    "management/AdministratorAccess" = { account_id = var.management_account_id, permission_set = "AdministratorAccess" }
    "bedrock/AdministratorAccess"    = { account_id = aws_organizations_account.bedrock.id, permission_set = "AdministratorAccess" }
    "bedrock/BedrockInference"       = { account_id = aws_organizations_account.bedrock.id, permission_set = "BedrockInference" }
  } : {}
}

resource "aws_ssoadmin_permission_set" "this" {
  for_each = local.permission_sets

  instance_arn     = local.sso_instance_arn
  name             = each.key
  description      = each.value.description
  session_duration = each.value.session_duration
}

resource "aws_ssoadmin_managed_policy_attachment" "administrator_access" {
  count = local.identity_center ? 1 : 0

  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this["AdministratorAccess"].arn
  managed_policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_ssoadmin_permission_set_inline_policy" "administrator_access" {
  count = local.identity_center && var.deny_bedrock_in_management_account ? 1 : 0

  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this["AdministratorAccess"].arn
  inline_policy      = data.aws_iam_policy_document.deny_bedrock_inference.json
}

data "aws_iam_policy_document" "bedrock_inference" {
  statement {
    sid = "InvokeAnyModel"
    actions = [
      "bedrock:InvokeModel*",
      "bedrock:CountTokens",
      "bedrock-mantle:CreateInference",
      "bedrock-mantle:CountTokens",
    ]
    resources = ["*"]
  }

  statement {
    sid = "DiscoverModels"
    actions = [
      "bedrock:ListFoundationModels",
      "bedrock:GetFoundationModel",
      "bedrock:GetFoundationModelAvailability",
      "bedrock:ListInferenceProfiles",
      "bedrock:GetInferenceProfile",
    ]
    resources = ["*"]
  }

  statement {
    sid = "SubscribeToModelsThroughBedrock"
    actions = [
      "aws-marketplace:Subscribe",
      "aws-marketplace:ViewSubscriptions",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:CalledViaLast"
      values   = ["bedrock.amazonaws.com"]
    }
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "bedrock_inference" {
  count = local.identity_center ? 1 : 0

  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this["BedrockInference"].arn
  inline_policy      = data.aws_iam_policy_document.bedrock_inference.json
}

resource "aws_identitystore_user" "this" {
  count = local.identity_center ? 1 : 0

  identity_store_id = local.identity_store_id
  user_name         = var.identity_center_user.user_name
  display_name      = "${var.identity_center_user.given_name} ${var.identity_center_user.family_name}"

  name {
    given_name  = var.identity_center_user.given_name
    family_name = var.identity_center_user.family_name
  }

  emails {
    value   = var.identity_center_user.email
    primary = true
  }
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each = local.account_assignments

  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  principal_type     = "USER"
  principal_id       = aws_identitystore_user.this[0].user_id
  target_type        = "AWS_ACCOUNT"
  target_id          = each.value.account_id

  # Policies must go first so that the roles in each account are created properly.
  depends_on = [
    aws_ssoadmin_managed_policy_attachment.administrator_access,
    aws_ssoadmin_permission_set_inline_policy.administrator_access,
    aws_ssoadmin_permission_set_inline_policy.bedrock_inference,
  ]
}

check "identity_center" {
  assert {
    condition     = var.identity_center_user == null || local.sso_instance_arn != null
    error_message = "identity_center_user is set, but IAM Identity Center isn't turned on in ${var.region}."
  }
}
