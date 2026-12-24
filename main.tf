
locals {
  deployment_name = "${var.project_name}-${var.environment}"
  ssm_services = toset([
    "ssm",
    "ssmmessages",
    "ec2messages"
  ])
}

module "vpc" {
  source = "./modules/vpc"

  project_name         = local.deployment_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security" {
  source = "./modules/security"

  vpc_id           = module.vpc.vpc_id
  vpc_cidr         = var.vpc_cidr
  project_name     = local.deployment_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

resource "aws_vpc_endpoint" "ssm" {
  for_each = local.ssm_services

  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = module.vpc.private_subnet_ids

  security_group_ids = [
    module.security.ssm_endpoint_sg_id
  ]

  tags = {
    Name = "${local.deployment_name}-${each.key}-endpoint"
  }
}

module "ecr" {
  source = "./modules/ecr"

  project_name = local.deployment_name
}

module "efs" {
  source = "./modules/efs"

  project_name          = local.deployment_name
  environment           = var.environment
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_sg_id
}

module "iam" {
  source = "./modules/iam"

  project_name  = local.deployment_name
  environment   = var.environment
  otp_topic_arn = module.notifications.otp_topic_arn

  users_table_arn       = module.dynamodb.users_table_arn
  contracts_table_arn   = module.dynamodb.contracts_table_arn
  rate_limits_table_arn = module.dynamodb.rate_limits_table_arn
  pdf_bucket_arn        = module.s3.bucket_arn
}

# --------------------------------------------------
# ALB MODULE (COMMENTED OUT — REPLACED BY NGINX LOAD BALANCER)
# --------------------------------------------------
# module "alb" {
#   source = "./modules/alb"
#
#   project_name       = local.deployment_name
#   vpc_id             = module.vpc.vpc_id
#   public_subnet_ids  = module.vpc.public_subnet_ids
#   private_subnet_ids = module.vpc.private_subnet_ids
#   public_alb_sg_id   = module.security.public_alb_sg_id
#   internal_alb_sg_id = module.security.internal_alb_sg_id
# }

# --------------------------------------------------
# CLOUDWATCH LOG GROUPS (GRAFANA DIRECT API — NO PROMETHEUS)
# --------------------------------------------------
resource "aws_cloudwatch_log_group" "frontend" {
  name              = "/veridox/${var.environment}/frontend"
  retention_in_days = 14

  tags = {
    Name        = "${local.deployment_name}-frontend-logs"
    Project     = local.deployment_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_cloudwatch_log_group" "backend" {
  name              = "/veridox/${var.environment}/backend"
  retention_in_days = 14

  tags = {
    Name        = "${local.deployment_name}-backend-logs"
    Project     = local.deployment_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_cloudwatch_log_group" "nginx_lb" {
  name              = "/veridox/${var.environment}/nginx-lb"
  retention_in_days = 14

  tags = {
    Name        = "${local.deployment_name}-nginx-lb-logs"
    Project     = local.deployment_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# --------------------------------------------------
# NGINX LOAD BALANCER (REPLACES PUBLIC & INTERNAL ALB)
# --------------------------------------------------
module "nginx_lb" {
  source = "./modules/nginx-lb"

  project_name          = local.deployment_name
  environment           = var.environment
  aws_region            = var.aws_region
  public_subnet_id      = module.vpc.public_subnet_ids[0]
  nginx_lb_sg_id        = module.security.nginx_lb_sg_id
  instance_profile_name = module.iam.nginx_lb_instance_profile_name
  key_pair_name         = var.key_pair_name
  instance_type         = "t3.small"
  cloudwatch_log_group  = aws_cloudwatch_log_group.nginx_lb.name
}
module "patch_management" {
  source       = "./modules/patch-management"
  environment  = var.environment
  project_name = local.deployment_name
}
module "frontend_asg" {
  source               = "./modules/ec2-asg"
  key_pair_name        = var.key_pair_name
  project_name         = local.deployment_name
  aws_region           = var.aws_region
  environment          = var.environment
  service              = "frontend"
  backend_upstream     = "${module.nginx_lb.nginx_lb_private_ip}:8081"
  users_table_name     = module.dynamodb.users_table_name
  contracts_table_name = module.dynamodb.contracts_table_name
  pdf_bucket_name      = module.s3.bucket_name
  private_subnet_ids   = module.vpc.private_subnet_ids
  ec2_sg_id            = module.security.frontend_ec2_sg_id

  instance_profile_name = module.iam.frontend_instance_profile_name
  # target_group_arn    = module.alb.frontend_target_group_arn

  efs_file_system_id  = ""
  efs_access_point_id = ""
  otp_topic_arn       = ""
  repository_url      = module.ecr.repository_url
  image_tag           = var.image_tag

  instance_type        = var.instance_type
  desired_capacity     = var.desired_capacity
  min_size             = var.min_size
  max_size             = var.max_size
  cloudwatch_log_group = aws_cloudwatch_log_group.frontend.name
}

module "backend_asg" {
  source = "./modules/ec2-asg"

  project_name       = local.deployment_name
  aws_region         = var.aws_region
  environment        = var.environment
  service            = "backend"
  backend_upstream   = ""
  key_pair_name      = var.key_pair_name
  private_subnet_ids = module.vpc.private_subnet_ids
  ec2_sg_id          = module.security.backend_ec2_sg_id

  instance_profile_name = module.iam.backend_instance_profile_name
  # target_group_arn     = module.alb.backend_target_group_arn
  users_table_name       = module.dynamodb.users_table_name
  contracts_table_name   = module.dynamodb.contracts_table_name
  rate_limits_table_name = module.dynamodb.rate_limits_table_name
  pdf_bucket_name        = module.s3.bucket_name
  efs_file_system_id     = module.efs.file_system_id
  efs_access_point_id    = module.efs.access_point_id
  otp_topic_arn          = module.notifications.otp_topic_arn
  repository_url         = module.ecr.repository_url
  image_tag              = var.image_tag
  instance_type          = var.instance_type
  desired_capacity       = var.desired_capacity
  min_size               = var.min_size
  max_size               = var.max_size
  cloudwatch_log_group   = aws_cloudwatch_log_group.backend.name
}

module "notifications" {
  source = "./modules/sns"

  project_name = local.deployment_name
  alert_email  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "ec2_cpu" {
  for_each = {
    frontend = module.frontend_asg.autoscaling_group_name
    backend  = module.backend_asg.autoscaling_group_name
  }

  alarm_name          = "${local.deployment_name}-${each.key}-high-cpu"
  alarm_description   = "Veridox ${each.key} Auto Scaling group CPU is high"
  comparison_operator = "GreaterThanOrEqualToThreshold"

  evaluation_periods = 2
  period             = 300
  metric_name        = "CPUUtilization"
  namespace          = "AWS/EC2"
  statistic          = "Average"
  threshold          = 80

  dimensions = {
    AutoScalingGroupName = each.value
  }

  treat_missing_data = "notBreaching"
  alarm_actions      = [module.notifications.topic_arn]
}

# ALB unhealthy targets alarm (commented out — replaced by Nginx LB)
# resource "aws_cloudwatch_metric_alarm" "alb_unhealthy" {
#   for_each = {
#     frontend = {
#       load_balancer = module.alb.public_alb_arn_suffix
#       target_group  = module.alb.frontend_target_group_arn_suffix
#     }
#     backend = {
#       load_balancer = module.alb.internal_alb_arn_suffix
#       target_group  = module.alb.backend_target_group_arn_suffix
#     }
#   }
#
#   alarm_name          = "${local.deployment_name}-${each.key}-unhealthy-targets"
#   alarm_description   = "Veridox ${each.key} ALB has unhealthy targets"
#   comparison_operator = "GreaterThanOrEqualToThreshold"
#
#   evaluation_periods = 2
#   period             = 300
#   metric_name        = "UnHealthyHostCount"
#   namespace          = "AWS/ApplicationELB"
#   statistic          = "Maximum"
#   threshold          = 1
#
#   dimensions = {
#     LoadBalancer = each.value.load_balancer
#     TargetGroup  = each.value.target_group
#   }
#
#   treat_missing_data = "notBreaching"
#   alarm_actions      = [module.notifications.topic_arn]
# }

# --------------------------------------------------
# DYNAMODB MODULE
# --------------------------------------------------

module "dynamodb" {
  source = "./modules/dynamodb"

  project_name         = local.deployment_name
  environment          = var.environment
  users_table_name     = "${local.deployment_name}-users"
  contracts_table_name = "${local.deployment_name}-contracts"

  point_in_time_recovery_enabled = true
  deletion_protection_enabled    = false
}


# --------------------------------------------------
# S3 MODULE
# --------------------------------------------------

module "s3" {
  source = "./modules/s3"

  project_name = local.deployment_name
  environment  = var.environment

  bucket_name = var.pdf_bucket_name

  versioning_enabled = true
  force_destroy      = false
}
# --------------------------------------------------
# BASTION HOST
# --------------------------------------------------

module "bastion" {
  source = "./modules/bastion"

  project_name          = local.deployment_name
  environment           = var.environment
  aws_region            = var.aws_region
  ssh_allowed_cidr      = var.ssh_allowed_cidr
  vpc_id                = module.vpc.vpc_id
  public_subnet_id      = module.vpc.public_subnet_ids[0]
  bastion_sg_id         = module.security.bastion_sg_id
  instance_profile_name = module.iam.bastion_instance_profile_name
  # Commented out — ALB replaced by Nginx Load Balancer
  # frontend_tg_arn     = module.alb.frontend_target_group_arn
  # backend_tg_arn      = module.alb.backend_target_group_arn
  # internal_alb_dns    = module.alb.internal_alb_dns_name
  frontend_asg_name   = module.frontend_asg.autoscaling_group_name
  backend_asg_name    = module.backend_asg.autoscaling_group_name
  nginx_lb_private_ip = module.nginx_lb.nginx_lb_private_ip
  grafana_private_ip  = module.monitoring.grafana_private_ip

  key_pair_name = var.key_pair_name
  instance_type = "t3.micro"
}
module "monitoring" {
  source = "./modules/monitoring"

  project_name          = local.deployment_name
  environment           = var.environment
  aws_region            = var.aws_region
  private_subnet_ids    = module.vpc.private_subnet_ids
  grafana_sg_id         = module.security.grafana_ec2_sg_id
  instance_profile_name = module.iam.monitoring_instance_profile_name

  frontend_log_group     = aws_cloudwatch_log_group.frontend.name
  backend_log_group      = aws_cloudwatch_log_group.backend.name
  nginx_log_group        = aws_cloudwatch_log_group.nginx_lb.name
  frontend_log_group_arn = aws_cloudwatch_log_group.frontend.arn
  backend_log_group_arn  = aws_cloudwatch_log_group.backend.arn
  nginx_log_group_arn    = aws_cloudwatch_log_group.nginx_lb.arn

  # monitoring_sg_id      = module.security.monitoring_ec2_sg_id
  instance_type         = "t3.small"
  grafana_instance_type = "t3.micro"
}