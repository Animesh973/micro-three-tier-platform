output "topic_arn" {
  description = "SNS topic ARN for CloudWatch alerts"
  value       = aws_sns_topic.alerts.arn
}

output "otp_topic_arn" {
  description = "Persistent SNS topic ARN for filtered OTP email subscriptions"
  value       = aws_sns_topic.otp.arn
}