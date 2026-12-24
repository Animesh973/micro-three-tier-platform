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

        Resource = [
          var.otp_topic_arn,
          "${var.otp_topic_arn}:*"
        ]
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
          "dynamodb:Query",
          "dynamodb:Scan"
        ]

        Resource = [
          var.users_table_arn,
          "${var.users_table_arn}/index/*",
          var.contracts_table_arn,
          "${var.contracts_table_arn}/index/*",
          var.rate_limits_table_arn,
          "${var.rate_limits_table_arn}/index/*"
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
          "s3:ListBucket"
        ]

        Resource = var.pdf_bucket_arn
      },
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


# --------------------------------------------------
# BASTION IAM ROLE (SERVICE DISCOVERY & IP SWITCHING)
# --------------------------------------------------

resource "aws_iam_role" "bastion" {
  name               = "${var.project_name}-bastion-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "bastion_ops" {
  name = "${var.project_name}-bastion-ops"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "DiscoverInstancesAndHealth"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribeSubnets",
          "autoscaling:DescribeAutoScalingGroups",
          "elasticloadbalancing:DescribeTargetHealth",
          "elasticloadbalancing:DescribeTargetGroups",
          "ssm:DescribeInstanceInformation"
        ]
        Resource = "*"
      },
      {
        Sid    = "SwitchSecondaryPrivateIp"
        Effect = "Allow"
        Action = [
          "ec2:AssignPrivateIpAddresses",
          "ec2:UnassignPrivateIpAddresses"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "bastion" {
  name = "${var.project_name}-bastion-instance-profile"
  role = aws_iam_role.bastion.name
}

# Prometheus EC2 service discovery role
resource "aws_iam_role" "monitoring" {
  name = "${var.project_name}-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"

        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-monitoring-role"
  }
}
resource "aws_iam_role_policy" "monitoring_discovery" {
  name = "${var.project_name}-monitoring-discovery-policy"
  role = aws_iam_role.monitoring.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeRegions"
        ]

        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "monitoring" {
  name = "${var.project_name}-monitoring-instance-profile"
  role = aws_iam_role.monitoring.name
}
resource "aws_iam_role_policy_attachment" "monitoring_ssm" {
  role       = aws_iam_role.monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Read-only CloudWatch Metrics, Logs Insights, and EC2 tag discovery for Grafana
resource "aws_iam_role_policy" "grafana_cloudwatch_read" {
  name = "${var.project_name}-grafana-cloudwatch-read"
  role = aws_iam_role.monitoring.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowGrafanaCloudWatchMetricsRead"
        Effect = "Allow"
        Action = [
          "cloudwatch:DescribeAlarmsForMetric",
          "cloudwatch:DescribeAlarmHistory",
          "cloudwatch:DescribeAlarms",
          "cloudwatch:ListMetrics",
          "cloudwatch:GetMetricData",
          "cloudwatch:GetInsightRuleReport"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowGrafanaCloudWatchLogsRead"
        Effect = "Allow"
        Action = [
          "logs:DescribeLogGroups",
          "logs:GetLogGroupFields",
          "logs:StartQuery",
          "logs:StopQuery",
          "logs:GetQueryResults",
          "logs:GetLogEvents"
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowGrafanaTagAndResourceDiscovery"
        Effect = "Allow"
        Action = [
          "ec2:DescribeTags",
          "tag:GetResources",
          "oam:ListSinks"
        ]
        Resource = "*"
      }
    ]
  })
}

# --------------------------------------------------
# NGINX LOAD BALANCER IAM ROLE (DYNAMIC ASG DISCOVERY)
# --------------------------------------------------

resource "aws_iam_role" "nginx_lb" {
  name               = "${var.project_name}-nginx-lb-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Name = "${var.project_name}-nginx-lb-role"
  }
}

resource "aws_iam_role_policy" "nginx_lb_discovery" {
  name = "${var.project_name}-nginx-lb-discovery-policy"
  role = aws_iam_role.nginx_lb.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "nginx_lb_ssm" {
  role       = aws_iam_role.nginx_lb.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Allow Nginx LB EC2 to push custom metrics (Veridox/EC2) and Nginx logs to CloudWatch
resource "aws_iam_role_policy_attachment" "nginx_lb_cloudwatch" {
  role       = aws_iam_role.nginx_lb.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_instance_profile" "nginx_lb" {
  name = "${var.project_name}-nginx-lb-instance-profile"
  role = aws_iam_role.nginx_lb.name
}