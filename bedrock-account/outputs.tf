output "bedrock_account_id" {
  value = local.bedrock_account_id
}

output "bedrock_role_arn" {
  value = aws_iam_role.bedrock.arn
}
