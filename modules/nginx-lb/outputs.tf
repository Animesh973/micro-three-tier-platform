output "nginx_lb_instance_id" {
  description = "Nginx load balancer EC2 instance ID"
  value       = aws_instance.nginx_lb.id
}

output "nginx_lb_public_ip" {
  description = "Stable Elastic IP assigned to the Nginx load balancer"
  value       = aws_eip.nginx_lb.public_ip
}

output "nginx_lb_private_ip" {
  description = "Private IP address of the Nginx load balancer"
  value       = aws_instance.nginx_lb.private_ip
}

output "nginx_lb_url" {
  description = "Public HTTP URL of the Nginx load balancer"
  value       = "http://${aws_eip.nginx_lb.public_ip}"
}
