# ALB Security Group outputs (commented out — replaced by Nginx LB)
# output "public_alb_sg_id" {
#   value = aws_security_group.public_alb.id
# }
#
# output "internal_alb_sg_id" {
#   value = aws_security_group.internal_alb.id
# }

output "nginx_lb_sg_id" {
  description = "Security group ID for Nginx load balancer EC2"
  value       = aws_security_group.nginx_lb.id
}

output "frontend_ec2_sg_id" {
  value = aws_security_group.frontend_ec2.id
}

output "backend_ec2_sg_id" {
  value = aws_security_group.backend_ec2.id
}

output "efs_sg_id" {
  value = aws_security_group.efs.id
}

output "ssm_endpoint_sg_id" {
  value = aws_security_group.ssm_endpoint.id
}
output "bastion_sg_id" {
  description = "Security group ID for Bastion EC2"
  value       = aws_security_group.bastion.id
}
# Commented out — Prometheus EC2 replaced by direct CloudWatch API datasource
# output "monitoring_ec2_sg_id" {
#   description = "Security group ID for Prometheus EC2"
#   value       = aws_security_group.monitoring_ec2.id
# }

output "grafana_ec2_sg_id" {
  description = "Security group ID for Grafana EC2"
  value       = aws_security_group.grafana_ec2.id
}