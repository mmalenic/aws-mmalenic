output "organization_id" {
  value = aws_organizations_organization.this.id
}

output "bedrock_account_id" {
  value = aws_organizations_account.bedrock.id
}

output "access_portal_url" {
  description = "The AWS access portal."
  value       = local.identity_center ? "https://${local.identity_store_id}.awsapps.com/start" : null
}

output "state_bucket" {
  description = "The bucket for backend.hcl."
  value       = aws_s3_bucket.state.id
}

output "identity_center_region" {
  value = local.identity_center ? var.region : null
}
