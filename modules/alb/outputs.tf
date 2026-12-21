output "public_alb_dns_name" {
  value = aws_lb.public.dns_name
}

output "public_alb_arn_suffix" {
  value = aws_lb.public.arn_suffix
}

output "internal_alb_dns_name" {
  value = aws_lb.internal.dns_name
}

output "internal_alb_arn_suffix" {
  value = aws_lb.internal.arn_suffix
}

output "frontend_target_group_arn" {
  value = aws_lb_target_group.frontend.arn
}

output "frontend_target_group_arn_suffix" {
  value = aws_lb_target_group.frontend.arn_suffix
}

output "backend_target_group_arn" {
  value = aws_lb_target_group.backend.arn
}

output "backend_target_group_arn_suffix" {
  value = aws_lb_target_group.backend.arn_suffix
}
