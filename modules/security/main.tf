
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Public access to Veridox ALB"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-ec2-sg"
  description = "Veridox EC2 application instances"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

resource "aws_security_group" "efs" {
  name        = "${var.project_name}-efs-sg"
  description = "EFS access from Veridox EC2 instances"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-efs-sg"
  }
}

resource "aws_security_group" "ssm_endpoint" {
  name        = "${var.project_name}-ssm-endpoint-sg"
  description = "SSM interface endpoint access"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-ssm-endpoint-sg"
  }
}

# Internet users can access the ALB over HTTP.
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# Only the ALB can access the EC2 frontend on port 80.
resource "aws_vpc_security_group_ingress_rule" "ec2_from_alb" {
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

# Only EC2 instances can mount EFS.
resource "aws_vpc_security_group_ingress_rule" "efs_from_ec2" {
  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = aws_security_group.ec2.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# EC2 instances can access the SSM endpoint over HTTPS.
resource "aws_vpc_security_group_ingress_rule" "ssm_from_ec2" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.ec2.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

# Permit outbound connections from the ALB.
resource "aws_vpc_security_group_egress_rule" "alb_outbound" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# EC2 needs outbound access for ECR, Atlas, SSM and external APIs.
resource "aws_vpc_security_group_egress_rule" "ec2_outbound" {
  security_group_id = aws_security_group.ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# EFS mount traffic.
resource "aws_vpc_security_group_egress_rule" "efs_outbound" {
  security_group_id = aws_security_group.efs.id
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "ssm_outbound" {
  security_group_id = aws_security_group.ssm_endpoint.id
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "-1"
}
