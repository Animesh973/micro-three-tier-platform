
output "alb_sg_id" {
  value = aws_security_group.alb.id
}

output "ec2_sg_id" {
  value = aws_security_group.ec2.id
}

output "efs_sg_id" {
  value = aws_security_group.efs.id
}

output "ssm_endpoint_sg_id" {
  value = aws_security_group.ssm_endpoint.id
}
