# Adopts the existing state bucket.

locals {
  import = var.import_bucket ? toset([local.bucket]) : toset([])
}

import {
  for_each = local.import
  to       = aws_s3_bucket.state
  id       = each.value
}

import {
  for_each = local.import
  to       = aws_s3_bucket_public_access_block.state
  id       = each.value
}

import {
  for_each = local.import
  to       = aws_s3_bucket_versioning.state
  id       = each.value
}

import {
  for_each = local.import
  to       = aws_s3_bucket_lifecycle_configuration.state
  id       = each.value
}

import {
  for_each = local.import
  to       = aws_s3_bucket_policy.state
  id       = each.value
}
