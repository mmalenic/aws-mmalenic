variable "aws_profile" {
  description = "AWS profile with administrator access to the management account."
  type        = string
  default     = "mmalenic_admin"
}

variable "region" {
  description = "Region for the provider. Organizations, IAM and Budgets are global, so this only sets where API calls are sent."
  type        = string
  default     = "ap-southeast-2"
}

variable "management_account_id" {
  description = "The existing management account id, which becomes the organization's management account."
  type        = string
}

variable "bedrock_account_name" {
  description = "Name of the member account that runs Amazon Bedrock."
  type        = string
  default     = "bedrock"
}

variable "bedrock_account_email" {
  description = "Root email for the new Bedrock account."
  type        = string
}

variable "deny_bedrock_in_management_account" {
  description = "Explicitly deny Bedrock inference to the management account's admin role and the AdministratorAccess permission set."
  type        = bool
  default     = true
}

variable "real_charges_limit_usd" {
  description = "Monthly limit of real charges in USD."
  type        = number
  default     = 50
}

variable "real_charges_alert_emails" {
  description = "Email addresses notified by the real_charges budget."
  type        = list(string)
}

variable "ai_cost_budget_limit_usd" {
  description = "Monthly limit in USD for the AI cost budget."
  type        = number
  default     = 250
}

variable "identity_center_user" {
  description = "IAM Identity Center user."
  type = object({
    user_name   = string
    given_name  = string
    family_name = string
    email       = string
  })
  default = null
}
