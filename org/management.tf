# Bedrock inference actions that are denied by the budget blocks' SCP in the bedrock account, and in
# every account by the AdministratorAccess permission set, so Bedrock only runs in the bedrock account
# through BedrockInference.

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
