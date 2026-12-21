output "file_system_id" {
  description = "EFS file system ID"
  value       = aws_efs_file_system.this.id
}

output "file_system_arn" {
  description = "EFS file system ARN"
  value       = aws_efs_file_system.this.arn
}

output "access_point_id" {
  description = "EFS access point ID for this environment"
  value       = aws_efs_access_point.app.id
}
