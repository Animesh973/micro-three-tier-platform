
variable "project_name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "environment" {
  type = string
}

variable "service" {
  description = "Application service launched by this Auto Scaling Group"
  type        = string

  validation {
    condition     = contains(["frontend", "backend"], var.service)
    error_message = "service must be either frontend or backend."
  }
}

variable "backend_upstream" {
  description = "Internal backend load balancer host:port used by the frontend"
  type        = string
  default     = ""
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "ec2_sg_id" {
  type = string
}

variable "instance_profile_name" {
  type = string
}

variable "target_group_arn" {
  description = "Optional legacy ALB target group ARN (unused when Nginx LB is enabled)"
  type        = string
  default     = ""
}

variable "efs_file_system_id" {
  type = string
}

variable "efs_access_point_id" {
  type    = string
  default = ""
}

variable "otp_topic_arn" {
  description = "Stable SNS topic ARN used by the backend for OTP delivery"
  type        = string
  default     = ""
}

variable "repository_url" {
  type = string
}

variable "image_tag" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "desired_capacity" {
  type    = number
  default = 2
}

variable "min_size" {
  type    = number
  default = 2
}

variable "max_size" {
  type    = number
  default = 4
}
variable "users_table_name" {
  description = "DynamoDB users table name"
  type        = string
}

variable "contracts_table_name" {
  description = "DynamoDB contracts table name"
  type        = string
}

variable "rate_limits_table_name" {
  description = "DynamoDB rate limits table name"
  type        = string
  default     = ""
}

variable "pdf_bucket_name" {
  description = "S3 bucket used to store uploaded PDF files"
  type        = string
}
variable "key_pair_name" {
  description = "EC2 key pair used for SSH access through Bastion"
  type        = string
}

variable "cloudwatch_log_group" {
  description = "CloudWatch Log Group name for container, bootstrap, and app logs"
  type        = string
  default     = ""
}