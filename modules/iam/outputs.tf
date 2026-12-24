
output "frontend_instance_profile_name" {
  value = aws_iam_instance_profile.frontend.name
}

output "backend_instance_profile_name" {
  value = aws_iam_instance_profile.backend.name
}

output "bastion_instance_profile_name" {
  value = aws_iam_instance_profile.bastion.name
}

output "ec2_role_arn" {
  value = aws_iam_role.backend.arn
}
output "monitoring_instance_profile_name" {
  value = aws_iam_instance_profile.monitoring.name
}

output "nginx_lb_instance_profile_name" {
  value = aws_iam_instance_profile.nginx_lb.name
}