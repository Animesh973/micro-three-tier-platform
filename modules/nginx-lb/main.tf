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

resource "aws_instance" "nginx_lb" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.nginx_lb_sg_id]
  key_name                    = var.key_pair_name
  associate_public_ip_address = true
  iam_instance_profile        = var.instance_profile_name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = 16
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    aws_region           = var.aws_region
    project_name         = var.project_name
    environment          = var.environment
    cloudwatch_log_group = var.cloudwatch_log_group
  })

  user_data_replace_on_change = true

  tags = {
    Name        = "${var.project_name}-nginx-lb"
    Project     = var.project_name
    Environment = var.environment
    Role        = "nginx-lb"
    ManagedBy   = "Terraform"
  }
}

# Stable Elastic IP so public URL stays fixed even if the Nginx LB instance is replaced
resource "aws_eip" "nginx_lb" {
  domain   = "vpc"
  instance = aws_instance.nginx_lb.id

  tags = {
    Name        = "${var.project_name}-nginx-lb-eip"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
