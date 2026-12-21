output "organization_id" {
  value = aws_organizations_organization.this.id
}

output "bedrock_account_id" {
  value = aws_organizations_account.bedrock.id
}
