output "bucket" {
  value = aws_s3_bucket.state.id
}

output "backend_config" {
  description = "The backend.hcl values."
  value       = <<-EOT
    bucket              = "${aws_s3_bucket.state.id}"
    allowed_account_ids = ["${var.management_account_id}"]
  EOT
}
