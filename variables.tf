
variable "aws_region" {
  type    = string
  default = "ap-southeast-2"
}

variable "environment" {
  type = string
}

variable "project_name" {
  type    = string
  default = "veridox"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "availability_zones" {
  type = list(string)

  default = [
    "ap-southeast-2a",
    "ap-southeast-2b"
  ]
}

variable "public_subnet_cidrs" {
  type = list(string)

  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
}

variable "private_subnet_cidrs" {
  type = list(string)

  default = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]
}

variable "alert_email" {
  type = string
}

variable "image_tag" {
  description = "Image tag prefix already pushed to ECR"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "desired_capacity" {
  type    = number
  default = 2
}
variable "backend_private_dns" {
  type = string
}
variable "min_size" {
  type    = number
  default = 2
}
variable "key_pair_name" {
  type = string
}

variable "max_size" {
  type    = number
  default = 4
}
variable "ssh_allowed_cidr" {
  type = string
}

variable "pdf_bucket_name" {
  description = "Globally unique S3 bucket name for Veridox PDF files"
  type        = string
}
