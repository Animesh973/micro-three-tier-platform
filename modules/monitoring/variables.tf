variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "monitoring_sg_id" {
  description = "Security group ID for Prometheus EC2 instance"
  type        = string
}

variable "grafana_sg_id" {
  description = "Security group ID for Grafana EC2 instance"
  type        = string
}

variable "instance_profile_name" {
  type = string
}

variable "instance_type" {
  description = "Prometheus EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "grafana_instance_type" {
  description = "Grafana EC2 instance type"
  type        = string
  default     = "t3.micro"
}