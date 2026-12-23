
variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "otp_topic_arn" {
  description = "SNS topic ARN used for per-user OTP email delivery"
  type        = string
}
variable "users_table_arn" {
  type = string
}

variable "contracts_table_arn" {
  type = string
}

variable "rate_limits_table_arn" {
  type = string
}

variable "pdf_bucket_arn" {
  type = string
}