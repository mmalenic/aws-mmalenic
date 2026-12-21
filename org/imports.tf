# One-time imports of resources that existed before this project. Delete this file after the
# first apply.
#
# The admin user and role are kept: Terraform signs in through them, so it can't recreate them.
# The other two are imported only so that Terraform deletes them and creates them as if it always
# had: the old admin_policy is replaced by assume-admin-role (its name forces a replacement), and
# the hand-made real_charges budget is replaced because the first plan and apply pass
# -replace=aws_budgets_budget.real_charges (see the README).

import {
  to = aws_iam_user.admin
  id = "admin"
}

import {
  to = aws_iam_user_policy_attachment.admin_sign_in_local_development
  id = "admin/arn:aws:iam::aws:policy/SignInLocalDevelopmentAccess"
}

import {
  to = aws_iam_role.admin
  id = "admin"
}

import {
  to = aws_iam_role_policy_attachment.admin_administrator_access
  id = "admin/arn:aws:iam::aws:policy/AdministratorAccess"
}

import {
  to = aws_iam_user_policy.assume_admin_role
  id = "admin:admin_policy"
}

import {
  to = aws_budgets_budget.real_charges
  id = "${var.management_account_id}:real_charges"
}
