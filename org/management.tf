# Denies bedrock API calls to the admin role, to prevent accidentally using outside of the bedrock
# account.

data "aws_iam_policy_document" "deny_bedrock_inference" {
  statement {
    sid    = "DenyBedrockInference"
    effect = "Deny"
    actions = [
      "bedrock:InvokeModel*",
      "bedrock:CreateModelInvocationJob",
      "bedrock-mantle:CreateInference",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "deny_bedrock_inference" {
  count = var.deny_bedrock_in_management_account ? 1 : 0

  name        = "DenyBedrockInference"
  description = "Bedrock must run in the bedrock account."
  policy      = data.aws_iam_policy_document.deny_bedrock_inference.json
}

resource "aws_iam_role_policy_attachment" "admin_deny_bedrock_inference" {
  count = var.deny_bedrock_in_management_account ? 1 : 0

  role       = aws_iam_role.admin.name
  policy_arn = aws_iam_policy.deny_bedrock_inference[0].arn
}
