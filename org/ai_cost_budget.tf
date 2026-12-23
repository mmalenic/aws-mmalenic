# The AI cost budget blocks Bedrock in the bedrock account at a significantly faster rate that regular
# budgets, usually within minutes instead of hours. This is not yet a valid terraform block so it's
# manually implemented using the ai-cost-budget.sh script.

data "aws_default_tags" "this" {}

locals {
  ai_cost_budget_name = "ai-cost-budget"

  ai_cost_budget = {
    budget = {
      BudgetName  = local.ai_cost_budget_name
      BudgetType  = "COST"
      TimeUnit    = "MONTHLY"
      BudgetLimit = { Amount = format("%.2f", var.ai_cost_budget_limit_usd), Unit = "USD" }
      Metrics     = ["PublicOnDemandCost"]
      FilterExpression = {
        And = [
          { Dimensions = { Key = "RECORD_TYPE", Values = ["Usage"], MatchOptions = ["CONTAINS"] } },
          { Dimensions = { Key = "USAGE_TYPE_GROUP", Values = ["Bedrock: Inference Model (Token)"] } },
          { Dimensions = { Key = "LINKED_ACCOUNT", Values = [aws_organizations_account.bedrock.id] } },
        ]
      }
    }

    notification = {
      NotificationType   = "ACTUAL"
      ComparisonOperator = "GREATER_THAN"
      Threshold          = 100
      ThresholdType      = "PERCENTAGE"
    }

    subscribers = [for address in var.real_charges_alert_emails : { SubscriptionType = "EMAIL", Address = address }]

    action = {
      NotificationType = "ACTUAL"
      ActionThreshold  = { ActionThresholdType = "PERCENTAGE", ActionThresholdValue = 100 }
      Definition       = { BlockServiceActionDefinition = { Service = "BEDROCK" } }
      ExecutionRoleArn = aws_iam_service_linked_role.budgets_action_execution.arn
      ApprovalModel    = "AUTOMATIC"
      Subscribers      = [for address in var.real_charges_alert_emails : { SubscriptionType = "EMAIL", Address = address }]
    }

    tags = [for key, value in data.aws_default_tags.this.tags : { Key = key, Value = value }]
  }
}

# The role AWS Budgets uses to create attach and update the block.
resource "aws_iam_service_linked_role" "budgets_action_execution" {
  aws_service_name = "actions.budgets.amazonaws.com"
}

resource "terraform_data" "ai_cost_budget_teardown" {
  # Destroy provisioners can only read their own resource, so keep what they need here.
  input = {
    account_id  = var.management_account_id
    budget_name = local.ai_cost_budget_name
    aws_profile = var.aws_profile
    script      = "${path.module}/scripts/ai-cost-budget.sh"
  }

  triggers_replace = [var.management_account_id, local.ai_cost_budget_name]

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} delete"
    environment = {
      AWS_PROFILE = self.input.aws_profile
      ACCOUNT_ID  = self.input.account_id
      BUDGET_NAME = self.input.budget_name
    }
  }

  # Destroy before the role so AWS Budgets can still remove its SCP.
  depends_on = [aws_iam_service_linked_role.budgets_action_execution]
}

resource "terraform_data" "ai_cost_budget" {
  triggers_replace = [terraform_data.ai_cost_budget_teardown.id, local.ai_cost_budget]

  provisioner "local-exec" {
    command = "${path.module}/scripts/ai-cost-budget.sh apply"
    environment = {
      AWS_PROFILE   = var.aws_profile
      ACCOUNT_ID    = var.management_account_id
      BUDGET_NAME   = local.ai_cost_budget_name
      BUDGET        = jsonencode(local.ai_cost_budget.budget)
      NOTIFICATION  = jsonencode(local.ai_cost_budget.notification)
      SUBSCRIBERS   = jsonencode(local.ai_cost_budget.subscribers)
      RESOURCE_TAGS = jsonencode(local.ai_cost_budget.tags)
      TAG_KEYS      = join("\n", keys(data.aws_default_tags.this.tags))
      ACTION_CREATE = jsonencode(merge(local.ai_cost_budget.action, { ActionType = "BLOCK_SERVICE" }))
      ACTION_UPDATE = jsonencode(local.ai_cost_budget.action)
    }
  }

  # AWS only allows blocking from an organization with SCPs turned on.
  depends_on = [aws_organizations_organization.this]
}

check "ai_cost_budget" {
  data "aws_budgets_budget" "ai_cost_budget" {
    name = local.ai_cost_budget_name

    depends_on = [terraform_data.ai_cost_budget]
  }

  assert {
    condition     = tonumber(data.aws_budgets_budget.ai_cost_budget.budget_limit[0].amount) == var.ai_cost_budget_limit_usd
    error_message = "The ${local.ai_cost_budget_name} budget's limit differs from ai_cost_budget_limit_usd."
  }
}
