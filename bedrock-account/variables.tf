variable "aws_profile" {
  description = "AWS profile with administrator access to the management account."
  type        = string
  default     = "mmalenic_admin"
}

variable "region" {
  description = "Region for the providers."
  type        = string
  default     = "ap-southeast-2"
}

variable "management_account_id" {
  description = "The organization's management account."
  type        = string
}

variable "bedrock_account_name" {
  description = "Name of the Bedrock member account."
  type        = string
  default     = "bedrock"
}

variable "login_user_name" {
  description = "IAM user in the management account that signs in."
  type        = string
  default     = "admin"
}

variable "bedrock_role_name" {
  description = "Role in the Bedrock account to configure."
  type        = string
  default     = "bedrock"
}

variable "copy_model_use_case" {
  description = "Copy the use case form submitted in the management account to the Bedrock account."
  type        = bool
  default     = true
}
