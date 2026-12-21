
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
