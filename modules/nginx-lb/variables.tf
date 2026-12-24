variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "public_subnet_id" {
  description = "Public subnet ID where the Nginx load balancer EC2 is launched"
  type        = string
}

variable "nginx_lb_sg_id" {
  description = "Security group ID for the Nginx load balancer EC2"
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile allowing EC2 instance discovery and SSM"
  type        = string
}

variable "key_pair_name" {
  description = "Existing AWS EC2 key pair for SSH access via Bastion"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the Nginx load balancer"
  type        = string
  default     = "t3.small"
}

variable "cloudwatch_log_group" {
  description = "CloudWatch Log Group name for Nginx LB access, error, and bootstrap logs"
  type        = string
  default     = ""
}
