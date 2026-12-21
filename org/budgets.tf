# Definitions for the AWS budgets for the whole organisation which counts across all accounts.

# Tracks real charges, i.e. any paid after credits, across the whole organisation.
resource "aws_budgets_budget" "real_charges" {
  name         = "real_charges"
  budget_type  = "COST"
  limit_amount = format("%.1f", var.real_charges_limit_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = var.real_charges_alert_emails
  }

  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = var.real_charges_alert_emails
  }

  notification {
    notification_type          = "FORECASTED"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = var.real_charges_alert_emails
  }
}

# Cuts off bedrock after 8 to 12 hours if the budget is reached.
resource "aws_budgets_budget_action" "real_charges_block_bedrock" {
  budget_name        = aws_budgets_budget.real_charges.name
  action_type        = "APPLY_SCP_POLICY"
  approval_model     = "AUTOMATIC"
  notification_type  = "ACTUAL"
  execution_role_arn = aws_iam_role.budgets_actions.arn

  action_threshold {
    action_threshold_type  = "PERCENTAGE"
    action_threshold_value = 100
  }

  definition {
    scp_action_definition {
      policy_id  = aws_organizations_policy.deny_bedrock_inference.id
      target_ids = [aws_organizations_account.bedrock.id]
    }
  }

  dynamic "subscriber" {
    for_each = toset(var.real_charges_alert_emails)

    content {
      address           = subscriber.value
      subscription_type = "EMAIL"
    }
  }
}

resource "aws_organizations_policy" "deny_bedrock_inference" {
  name        = "DenyBedrockInference"
  description = "Attached to the bedrock account when real charges pass the monthly limit."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_bedrock_inference.json
}

data "aws_iam_policy_document" "budgets_actions_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["budgets.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.management_account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:budgets::${var.management_account_id}:budget/*"]
    }
  }
}

resource "aws_iam_role" "budgets_actions" {
  name               = "budgets-actions"
  description        = "Assumed by AWS Budgets to run budget actions."
  assume_role_policy = data.aws_iam_policy_document.budgets_actions_trust.json
}

data "aws_iam_policy_document" "budgets_actions" {
  statement {
    actions = [
      "organizations:AttachPolicy",
      "organizations:DetachPolicy",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "budgets_actions" {
  name   = "apply-scp"
  role   = aws_iam_role.budgets_actions.id
  policy = data.aws_iam_policy_document.budgets_actions.json
}
