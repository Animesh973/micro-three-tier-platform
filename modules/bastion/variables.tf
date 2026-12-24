variable "key_pair_name" {
  description = "Existing AWS EC2 key pair used by Bastion and private EC2 instances"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "Your public IPv4 address in CIDR notation"
  type        = string

  validation {
    condition     = can(cidrhost(var.ssh_allowed_cidr, 0))
    error_message = "Provide a valid IPv4 CIDR, for example 203.0.113.10/32."
  }
}
variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_id" {
  type = string
}

variable "bastion_sg_id" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "instance_profile_name" {
  description = "IAM instance profile attached to the Bastion host"
  type        = string
}

variable "frontend_tg_arn" {
  description = "Optional legacy frontend ALB target group ARN"
  type        = string
  default     = ""
}

variable "backend_tg_arn" {
  description = "Optional legacy backend internal ALB target group ARN"
  type        = string
  default     = ""
}

variable "frontend_asg_name" {
  description = "Frontend Auto Scaling Group name"
  type        = string
}

variable "backend_asg_name" {
  description = "Backend Auto Scaling Group name"
  type        = string
}

variable "internal_alb_dns" {
  description = "Optional legacy internal backend ALB DNS name"
  type        = string
  default     = ""
}

variable "nginx_lb_private_ip" {
  description = "Private IP address of the Nginx load balancer EC2 instance"
  type        = string
}

variable "grafana_private_ip" {
  description = "Private IP address of the Grafana EC2 instance for Nginx reverse proxy"
  type        = string
}