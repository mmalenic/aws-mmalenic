output "bedrock_account_id" {
  value = local.bedrock_account_id
}

output "bedrock_role_arn" {
  value = aws_iam_role.bedrock.arn
}

output "aws_config_profiles" {
  description = "Profiles to add to ~/.aws/config."
  value       = <<-EOT
    # Coding agents: Bedrock-only role in the bedrock account (mmalenic -> bedrock).
    [profile mmalenic_bedrock]
    region         = ${var.region}
    source_profile = mmalenic
    role_arn       = ${aws_iam_role.bedrock.arn}

    # Administering the bedrock account (mmalenic -> admin -> OrganizationAccountAccessRole).
    [profile mmalenic_bedrock_admin]
    region         = ${var.region}
    source_profile = mmalenic_admin
    role_arn       = arn:aws:iam::${local.bedrock_account_id}:role/OrganizationAccountAccessRole
  EOT
}
