
output "users_table_name" {
  description = "DynamoDB users table name"
  value       = aws_dynamodb_table.users.name
}

output "users_table_arn" {
  description = "DynamoDB users table ARN"
  value       = aws_dynamodb_table.users.arn
}

output "contracts_table_name" {
  description = "DynamoDB contracts table name"
  value       = aws_dynamodb_table.contracts.name
}

output "contracts_table_arn" {
  description = "DynamoDB contracts table ARN"
  value       = aws_dynamodb_table.contracts.arn
}
output "rate_limits_table_arn" {
  value = aws_dynamodb_table.rate_limits.arn
}

output "rate_limits_table_name" {
  value = aws_dynamodb_table.rate_limits.name
}