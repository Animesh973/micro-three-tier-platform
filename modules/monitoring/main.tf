data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# --------------------------------------------------
# PROMETHEUS EC2 INSTANCE
# --------------------------------------------------

resource "aws_instance" "monitoring" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.private_subnet_ids[0]
  vpc_security_group_ids = [var.monitoring_sg_id]

  iam_instance_profile = var.instance_profile_name

  associate_public_ip_address = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.project_name}-prometheus"
    Project     = var.project_name
    Environment = var.environment
    Role        = "prometheus"
    ManagedBy   = "Terraform"
  }

  user_data = templatefile("${path.module}/prometheus_user_data.sh.tftpl", {
    aws_region   = var.aws_region
    environment  = var.environment
    project_name = var.project_name
  })

  user_data_replace_on_change = true
}

# --------------------------------------------------
# GRAFANA EC2 INSTANCE (SEPARATE FROM PROMETHEUS)
# --------------------------------------------------

resource "aws_instance" "grafana" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.grafana_instance_type
  subnet_id              = length(var.private_subnet_ids) > 1 ? var.private_subnet_ids[1] : var.private_subnet_ids[0]
  vpc_security_group_ids = [var.grafana_sg_id]

  iam_instance_profile = var.instance_profile_name

  associate_public_ip_address = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.project_name}-grafana"
    Project     = var.project_name
    Environment = var.environment
    Role        = "grafana"
    ManagedBy   = "Terraform"
  }

  user_data = templatefile("${path.module}/grafana_user_data.sh.tftpl", {
    aws_region             = var.aws_region
    environment            = var.environment
    project_name           = var.project_name
    prometheus_private_ip  = aws_instance.monitoring.private_ip
    ec2_dashboard_json     = jsonencode(jsondecode(file("${path.module}/dashboards/ec2-infrastructure.json")))
    backend_dashboard_json = jsonencode(jsondecode(file("${path.module}/dashboards/backend-application.json")))
  })

  user_data_replace_on_change = true

  depends_on = [aws_instance.monitoring]
}
