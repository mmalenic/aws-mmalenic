# The main bedrock account configuration module.

locals {
  login_user_arn = "arn:aws:iam::${var.management_account_id}:user/${var.login_user_name}"
}

data "aws_iam_policy_document" "bedrock_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [local.login_user_arn]
    }

    condition {
      test     = "Bool"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["true"]
    }
  }
}

resource "aws_iam_role" "bedrock" {
  provider = aws.bedrock

  name                 = var.bedrock_role_name
  description          = "Invoke Amazon Bedrock models, assumed by ${var.login_user_name}."
  assume_role_policy   = data.aws_iam_policy_document.bedrock_trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "bedrock_invoke" {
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

resource "aws_iam_role_policy" "bedrock_invoke" {
  provider = aws.bedrock

  name   = "invoke-bedrock-models"
  role   = aws_iam_role.bedrock.id
  policy = data.aws_iam_policy_document.bedrock_invoke.json
}

data "aws_iam_policy_document" "assume_bedrock_role" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [aws_iam_role.bedrock.arn]
  }
}

resource "aws_iam_user_policy" "assume_bedrock_role" {
  name   = "assume-bedrock-account-role"
  user   = var.login_user_name
  policy = data.aws_iam_policy_document.assume_bedrock_role.json
}

data "aws_bedrock_use_case_for_model_access" "management" {
  count = var.copy_model_use_case ? 1 : 0
}

resource "aws_bedrock_use_case_for_model_access" "bedrock" {
  count    = var.copy_model_use_case ? 1 : 0
  provider = aws.bedrock

  form_data = data.aws_bedrock_use_case_for_model_access.management[0].form_data
}
