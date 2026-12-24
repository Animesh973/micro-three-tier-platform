# Prometheus outputs (commented out — Grafana now queries CloudWatch directly)
# output "monitoring_instance_id" {
#   description = "Prometheus EC2 instance ID (legacy alias)"
#   value       = aws_instance.monitoring.id
# }
#
# output "monitoring_private_ip" {
#   description = "Prometheus EC2 private IP (legacy alias)"
#   value       = aws_instance.monitoring.private_ip
# }
#
# output "prometheus_instance_id" {
#   description = "Prometheus EC2 instance ID"
#   value       = aws_instance.monitoring.id
# }
#
# output "prometheus_private_ip" {
#   description = "Prometheus EC2 private IP address"
#   value       = aws_instance.monitoring.private_ip
# }

output "grafana_instance_id" {
  description = "Grafana EC2 instance ID"
  value       = aws_instance.grafana.id
}

output "grafana_private_ip" {
  description = "Grafana EC2 private IP address"
  value       = aws_instance.grafana.private_ip
}
