variable "management_account_id" {
  description = "The management account."
  type        = string
}

variable "region" {
  description = "Region of the state bucket."
  type        = string
  default     = "ap-southeast-2"
}

variable "import_bucket" {
  description = "Import the existing state bucket instead of creating it."
  type        = bool
  default     = false
}
