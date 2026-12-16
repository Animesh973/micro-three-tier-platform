
module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security" {
  source = "./modules/security"

  vpc_id       = module.vpc.vpc_id
  vpc_cidr     = var.vpc_cidr
  project_name = var.project_name
}

# SSM interface endpoints.
locals {
  ssm_services = toset([
    "ssm",
    "ssmmessages",
    "ec2messages"
  ])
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
    Name = "${var.project_name}-${each.key}-endpoint"
  }
}

module "ecr" {
  source = "./modules/ecr"

  project_name = var.project_name
}

module "efs" {
  source = "./modules/efs"

  project_name          = var.project_name
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_sg_id
}

module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

module "alb" {
  source = "./modules/alb"

  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
}

module "ec2_asg" {
  source = "./modules/ec2-asg"

  project_name = var.project_name
  aws_region   = var.aws_region
  environment  = var.environment

  private_subnet_ids = module.vpc.private_subnet_ids
  ec2_sg_id          = module.security.ec2_sg_id

  instance_profile_name = module.iam.instance_profile_name
  target_group_arn      = module.alb.target_group_arn

  efs_file_system_id = module.efs.file_system_id
  repository_url     = module.ecr.repository_url
  image_tag          = var.image_tag

  instance_type    = var.instance_type
  desired_capacity = var.desired_capacity
  min_size         = var.min_size
  max_size         = var.max_size
}

module "notifications" {
  source = "./modules/sns"

  project_name = var.project_name
  alert_email  = var.alert_email
}

# Alarm when EC2 Auto Scaling group average CPU is high.
resource "aws_cloudwatch_metric_alarm" "ec2_cpu" {
  alarm_name          = "${var.project_name}-ec2-high-cpu"
  alarm_description   = "Veridox EC2 Auto Scaling group CPU is high"
  comparison_operator = "GreaterThanOrEqualToThreshold"

  evaluation_periods = 2
  period             = 300
  metric_name        = "CPUUtilization"
  namespace          = "AWS/EC2"
  statistic          = "Average"
  threshold          = 80

  dimensions = {
    AutoScalingGroupName = module.ec2_asg.autoscaling_group_name
  }

  treat_missing_data = "notBreaching"
  alarm_actions      = [module.notifications.topic_arn]
}

# Alarm when the ALB has unhealthy EC2 targets.
resource "aws_cloudwatch_metric_alarm" "alb_unhealthy" {
  alarm_name          = "${var.project_name}-alb-unhealthy-targets"
  alarm_description   = "Veridox ALB has unhealthy EC2 targets"
  comparison_operator = "GreaterThanOrEqualToThreshold"

  evaluation_periods = 2
  period             = 300
  metric_name        = "UnHealthyHostCount"
  namespace          = "AWS/ApplicationELB"
  statistic          = "Maximum"
  threshold          = 1

  dimensions = {
    LoadBalancer = module.alb.alb_arn_suffix
    TargetGroup  = module.alb.target_group_arn_suffix
  }

  treat_missing_data = "notBreaching"
  alarm_actions      = [module.notifications.topic_arn]
}
