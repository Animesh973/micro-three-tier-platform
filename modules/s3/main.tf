
# --------------------------------------------------
# S3 BUCKET
# --------------------------------------------------

resource "aws_s3_bucket" "pdf_storage" {
  bucket        = var.bucket_name
  force_destroy = var.force_destroy

  tags = {
    Name        = "${var.project_name}-pdf-storage"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}


# --------------------------------------------------
# BLOCK PUBLIC ACCESS
# --------------------------------------------------

resource "aws_s3_bucket_public_access_block" "pdf_storage" {
  bucket = aws_s3_bucket.pdf_storage.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}


# --------------------------------------------------
# SERVER-SIDE ENCRYPTION
# --------------------------------------------------

resource "aws_s3_bucket_server_side_encryption_configuration" "pdf_storage" {
  bucket = aws_s3_bucket.pdf_storage.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }

    bucket_key_enabled = true
  }
}


# --------------------------------------------------
# VERSIONING
# --------------------------------------------------

resource "aws_s3_bucket_versioning" "pdf_storage" {
  bucket = aws_s3_bucket.pdf_storage.id

  versioning_configuration {
    status = var.versioning_enabled ? "Enabled" : "Suspended"
  }
}


# --------------------------------------------------
# TLS-ONLY ACCESS
# --------------------------------------------------

resource "aws_s3_bucket_policy" "require_tls" {
  bucket = aws_s3_bucket.pdf_storage.id

  depends_on = [
    aws_s3_bucket_public_access_block.pdf_storage
  ]

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"

        Action = "s3:*"

        Resource = [
          aws_s3_bucket.pdf_storage.arn,
          "${aws_s3_bucket.pdf_storage.arn}/*"
        ]

        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}
