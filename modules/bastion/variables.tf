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