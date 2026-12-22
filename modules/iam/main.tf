data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "frontend" {
  name               = "${var.project_name}-frontend-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role" "backend" {
  name               = "${var.project_name}-backend-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

locals {
  roles = {
    frontend = aws_iam_role.frontend.name
    backend  = aws_iam_role.backend.name
  }
}

resource "aws_iam_role_policy_attachment" "ssm" {
  for_each = local.roles

  role       = each.value
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "ecr" {
  for_each = local.roles

  role       = each.value
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  for_each = local.roles

  role       = each.value
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_role_policy" "backend_application_parameters" {
  name = "${var.project_name}-backend-read-application-parameters"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters"
        ]
        Resource = "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter/veridox/${var.environment}/application/*"
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
      }
    ]
  })
}


resource "aws_iam_role_policy" "backend_otp_topic" {
  name = "${var.project_name}-backend-otp-topic"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowTopicOperations"
        Effect = "Allow"

        Action = [
          "sns:ListSubscriptionsByTopic",
          "sns:Publish",
          "sns:Subscribe"
        ]

        Resource = var.otp_topic_arn
      },
      {
        Sid    = "AllowSubscriptionOperations"
        Effect = "Allow"

        Action = [
          "sns:GetSubscriptionAttributes",
          "sns:SetSubscriptionAttributes",
          "sns:Unsubscribe"
        ]

        Resource = "${var.otp_topic_arn}:*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "frontend" {
  name = "${var.project_name}-frontend-instance-profile"
  role = aws_iam_role.frontend.name
}

resource "aws_iam_instance_profile" "backend" {
  name = "${var.project_name}-backend-instance-profile"
  role = aws_iam_role.backend.name
}

# --------------------------------------------------
# BACKEND DYNAMODB ACCESS
# --------------------------------------------------

resource "aws_iam_role_policy" "backend_dynamodb" {
  name = "${var.project_name}-backend-dynamodb-access"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query"
        ]

        Resource = [
          var.users_table_arn,
          "${var.users_table_arn}/index/*",
          var.contracts_table_arn,
          "${var.contracts_table_arn}/index/*"
        ]
      }
    ]
  })
}


# --------------------------------------------------
# BACKEND S3 PDF ACCESS
# --------------------------------------------------

resource "aws_iam_role_policy" "backend_s3" {
  name = "${var.project_name}-backend-s3-access"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = "${var.pdf_bucket_arn}/*"
      }
    ]
  })
}
