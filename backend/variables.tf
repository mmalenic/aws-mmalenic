variable "management_account_id" {
  description = "The management account."
  type        = string
}

variable "region" {
  description = "Region of the state bucket."
  type        = string
  default     = "ap-southeast-2"
}
