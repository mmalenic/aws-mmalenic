# Creates roles and users for organisation accounts.

locals {
  admin_name     = "admin"
  admin_user_arn = "arn:aws:iam::${var.management_account_id}:user/${local.admin_name}"
  admin_role_arn = "arn:aws:iam::${var.management_account_id}:role/${local.admin_name}"
}

resource "aws_iam_user" "admin" {
  name = local.admin_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_user_policy_attachment" "admin_sign_in_local_development" {
  user       = aws_iam_user.admin.name
  policy_arn = "arn:aws:iam::aws:policy/SignInLocalDevelopmentAccess"

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_iam_policy_document" "admin_user" {
  statement {
    actions   = ["sts:AssumeRole"]
    resources = [local.admin_role_arn]
  }
}

resource "aws_iam_user_policy" "assume_admin_role" {
  name   = "assume-admin-role"
  user   = aws_iam_user.admin.name
  policy = data.aws_iam_policy_document.admin_user.json
}

data "aws_iam_policy_document" "admin_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [local.admin_user_arn]
    }

    condition {
      test     = "Bool"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["true"]
    }
  }
}

resource "aws_iam_role" "admin" {
  name                 = local.admin_name
  description          = "Admin access assumed by the admin user."
  assume_role_policy   = data.aws_iam_policy_document.admin_trust.json
  max_session_duration = 3600

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "admin_administrator_access" {
  role       = aws_iam_role.admin.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"

  lifecycle {
    prevent_destroy = true
  }
}
