# Find the latest Ubuntu 24.04 AMI.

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

# Create Bastion EC2 instance.
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.bastion_sg_id]
  key_name                    = var.key_pair_name
  associate_public_ip_address = true

  iam_instance_profile = var.instance_profile_name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = templatefile(
    "${path.module}/user_data.sh.tftpl",
    {
      aws_region          = var.aws_region
      project_name        = var.project_name
      environment         = var.environment
      frontend_tg_arn     = var.frontend_tg_arn
      backend_tg_arn      = var.backend_tg_arn
      frontend_asg_name   = var.frontend_asg_name
      backend_asg_name    = var.backend_asg_name
      internal_alb_dns    = var.internal_alb_dns
      nginx_lb_private_ip = var.nginx_lb_private_ip
      grafana_private_ip  = var.grafana_private_ip
    }
  )

  user_data_replace_on_change = true

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.project_name}-bastion"
    Project     = var.project_name
    Environment = var.environment
    Role        = "Bastion"
  }
}