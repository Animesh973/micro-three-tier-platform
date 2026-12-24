
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_launch_template" "app" {
  name_prefix   = "${var.project_name}-${var.service}-launch-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_pair_name
  iam_instance_profile {
    name = var.instance_profile_name
  }

  vpc_security_group_ids = [var.ec2_sg_id]

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = base64encode(templatefile(
    "${path.module}/user_data.sh.tftpl",
    {
      aws_region             = var.aws_region
      environment            = var.environment
      project_name           = var.project_name
      service                = var.service
      backend_upstream       = var.backend_upstream
      efs_file_system_id     = var.efs_file_system_id
      efs_access_point_id    = var.efs_access_point_id
      sns_otp_topic_arn      = var.otp_topic_arn
      repository_url         = var.repository_url
      image_tag              = var.image_tag
      users_table_name       = var.users_table_name
      contracts_table_name   = var.contracts_table_name
      rate_limits_table_name = var.rate_limits_table_name
      pdf_bucket_name        = var.pdf_bucket_name
      cloudwatch_log_group   = var.cloudwatch_log_group
      install_node_exporter  = "false"
    }
  ))

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "${var.project_name}-${var.service}-ec2"
      Project     = var.project_name
      PatchGroup  = "${var.project_name}-${var.service}-patch-group"
      Environment = var.environment
      Service     = var.service
      Role        = var.service
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "app" {
  name                = "${var.project_name}-${var.service}-asg"
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity
  vpc_zone_identifier = var.private_subnet_ids

  # Commented out — ALB replaced by Nginx Load Balancer
  # target_group_arns = [var.target_group_arn]

  health_check_type         = "EC2"
  health_check_grace_period = 600

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.service}-ec2"
    propagate_at_launch = true
  }
  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }
  tag {
    key                 = "Role"
    value               = var.service
    propagate_at_launch = true
  }
  tag {
    key                 = "PatchGroup"
    value               = "${var.project_name}-${var.service}-patch-group"
    propagate_at_launch = true
  }

  tag {
    key                 = "Service"
    value               = var.service
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 100
      max_healthy_percentage = 150
      instance_warmup        = 600
    }
  }

  depends_on = [
    aws_launch_template.app
  ]
}

resource "aws_autoscaling_policy" "cpu" {
  name                   = "${var.project_name}-${var.service}-cpu-scaling"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    target_value = 60

    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
  }
}
