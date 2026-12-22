
aws_region = "ap-southeast-2"

project_name = "veridox"

vpc_cidr = "10.0.0.0/16"

environment = "dev"

availability_zones = [
  "ap-southeast-2a",
  "ap-southeast-2b"
]

public_subnet_cidrs = [
  "10.0.1.0/24",
  "10.0.2.0/24"
]

private_subnet_cidrs = [
  "10.0.11.0/24",
  "10.0.12.0/24"
]
alert_email = "animeshj425@gmail.com"

image_tag           = "dev"
instance_type       = "t3.small"
desired_capacity    = 1
min_size            = 1
max_size            = 3
pdf_bucket_name     = "veridox-dev-pdf-storage-272037674678"
backend_private_dns = "backend.veridox.internal"
key_pair_name    = "devops-key"
ssh_allowed_cidr = "115.246.57.124/32"
environment      = "dev"
alert_email      = "animeshj425@gmail.com"
image_tag        = "latest"
pdf_bucket_name  = "veridox-dev-pdf-storage-272037674678"