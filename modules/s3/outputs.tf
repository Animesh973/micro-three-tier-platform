
output "bucket_name" {
  description = "S3 bucket name for PDF storage"
  value       = aws_s3_bucket.pdf_storage.bucket
}

output "bucket_arn" {
  description = "S3 bucket ARN"
  value       = aws_s3_bucket.pdf_storage.arn
}

output "bucket_region" {
  description = "S3 bucket region"
  value       = aws_s3_bucket.pdf_storage.region
}
