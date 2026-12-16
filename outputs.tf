
output "aws_region" {
  value = var.aws_region
}

output "project_name" {
  value = var.project_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "nat_gateway_id" {
  value = module.vpc.nat_gateway_id
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "target_group_arn" {
  value = module.alb.target_group_arn
}

output "autoscaling_group_name" {
  value = module.ec2_asg.autoscaling_group_name
}

output "launch_template_id" {
  value = module.ec2_asg.launch_template_id
}

output "ubuntu_ami_id" {
  value = module.ec2_asg.ami_id
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "efs_file_system_id" {
  value = module.efs.file_system_id
}

output "ec2_instance_profile" {
  value = module.iam.instance_profile_name
}

output "sns_topic_arn" {
  value = module.notifications.topic_arn
}

output "ssm_endpoint_ids" {
  value = {
    for service, endpoint in aws_vpc_endpoint.ssm :
    service => endpoint.id
  }
}
