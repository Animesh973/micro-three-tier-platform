# --------------------------------------------------
# ALB SECURITY GROUPS (COMMENTED OUT — REPLACED BY NGINX LB)
# --------------------------------------------------
# resource "aws_security_group" "public_alb" {
#   name        = "${var.project_name}-public-alb-sg"
#   description = "Public access to the Veridox frontend ALB"
#   vpc_id      = var.vpc_id
#
#   tags = {
#     Name = "${var.project_name}-public-alb-sg"
#   }
# }
#
# resource "aws_security_group" "internal_alb" {
#   name        = "${var.project_name}-internal-alb-sg"
#   description = "Frontend instances can access the backend ALB"
#   vpc_id      = var.vpc_id
#
#   tags = {
#     Name = "${var.project_name}-internal-alb-sg"
#   }
# }

# --------------------------------------------------
# NGINX LOAD BALANCER SECURITY GROUP
# --------------------------------------------------
resource "aws_security_group" "nginx_lb" {
  name        = "${var.project_name}-nginx-lb-sg"
  description = "Public Nginx reverse proxy and load balancer replacing ALBs"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-nginx-lb-sg"
  }
}

resource "aws_security_group" "frontend_ec2" {
  name        = "${var.project_name}-frontend-ec2-sg"
  description = "Frontend instances accept traffic only from the Nginx LB"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-frontend-ec2-sg"
  }
}

resource "aws_security_group" "backend_ec2" {
  name        = "${var.project_name}-backend-ec2-sg"
  description = "Backend instances accept traffic only from the Nginx LB"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-backend-ec2-sg"
  }
}

resource "aws_security_group" "efs" {
  name        = "${var.project_name}-efs-sg"
  description = "EFS access from Veridox backend instances"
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

# --------------------------------------------------
# ALB INGRESS RULES (COMMENTED OUT — REPLACED BY NGINX LB)
# --------------------------------------------------
# resource "aws_vpc_security_group_ingress_rule" "public_alb_http" {
#   security_group_id = aws_security_group.public_alb.id
#   cidr_ipv4         = "0.0.0.0/0"
#   from_port         = 80
#   to_port           = 80
#   ip_protocol       = "tcp"
# }
#
# resource "aws_vpc_security_group_ingress_rule" "internal_alb_backend" {
#   security_group_id            = aws_security_group.internal_alb.id
#   referenced_security_group_id = aws_security_group.frontend_ec2.id
#   description                  = "Allow frontend instances to reach internal backend ALB"
#   from_port                    = 8081
#   to_port                      = 8081
#   ip_protocol                  = "tcp"
# }
#
# resource "aws_vpc_security_group_ingress_rule" "internal_alb_from_bastion" {
#   security_group_id            = aws_security_group.internal_alb.id
#   referenced_security_group_id = aws_security_group.bastion.id
#   description                  = "Allow bastion diagnostics against internal backend ALB"
#   from_port                    = 8081
#   to_port                      = 8081
#   ip_protocol                  = "tcp"
# }
#
# resource "aws_vpc_security_group_ingress_rule" "frontend_from_public_alb" {
#   security_group_id            = aws_security_group.frontend_ec2.id
#   referenced_security_group_id = aws_security_group.public_alb.id
#   description                  = "Allow public ALB to reach frontend instances"
#   from_port                    = 80
#   to_port                      = 80
#   ip_protocol                  = "tcp"
# }
#
# resource "aws_vpc_security_group_ingress_rule" "backend_from_internal_alb" {
#   security_group_id            = aws_security_group.backend_ec2.id
#   referenced_security_group_id = aws_security_group.internal_alb.id
#   description                  = "Allow internal ALB traffic and health checks to backend instances"
#   from_port                    = 8081
#   to_port                      = 8081
#   ip_protocol                  = "tcp"
# }

# --------------------------------------------------
# NGINX LOAD BALANCER RULES
# --------------------------------------------------
resource "aws_vpc_security_group_ingress_rule" "nginx_lb_http" {
  security_group_id = aws_security_group.nginx_lb.id
  description       = "Allow public HTTP traffic to Nginx load balancer"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nginx_lb_backend_from_frontend" {
  security_group_id            = aws_security_group.nginx_lb.id
  referenced_security_group_id = aws_security_group.frontend_ec2.id
  description                  = "Allow frontend instances to reach internal backend pool on Nginx LB"
  from_port                    = 8081
  to_port                      = 8081
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nginx_lb_backend_from_bastion" {
  security_group_id            = aws_security_group.nginx_lb.id
  referenced_security_group_id = aws_security_group.bastion.id
  description                  = "Allow Bastion diagnostics against Nginx LB backend pool"
  from_port                    = 8081
  to_port                      = 8081
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nginx_lb_ssh_from_bastion" {
  security_group_id            = aws_security_group.nginx_lb.id
  referenced_security_group_id = aws_security_group.bastion.id
  description                  = "Allow SSH from Bastion to Nginx LB"
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "frontend_from_nginx_lb" {
  security_group_id            = aws_security_group.frontend_ec2.id
  referenced_security_group_id = aws_security_group.nginx_lb.id
  description                  = "Allow Nginx LB traffic and health checks to frontend instances"
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "backend_from_nginx_lb" {
  security_group_id            = aws_security_group.backend_ec2.id
  referenced_security_group_id = aws_security_group.nginx_lb.id
  description                  = "Allow Nginx LB traffic and health checks to backend instances"
  from_port                    = 8081
  to_port                      = 8081
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "ssm_from_nginx_lb" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.nginx_lb.id
  description                  = "Allow Nginx LB EC2 to reach SSM VPC endpoints"
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "nginx_lb_outbound" {
  security_group_id = aws_security_group.nginx_lb.id
  description       = "Allow Nginx LB outbound traffic to frontend/backend instances and AWS APIs"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "efs_from_backend" {
  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = aws_security_group.backend_ec2.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "ssm_from_frontend" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.frontend_ec2.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "ssm_from_backend" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.backend_ec2.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

# --------------------------------------------------
# ALB EGRESS RULES (COMMENTED OUT — REPLACED BY NGINX LB)
# --------------------------------------------------
# resource "aws_vpc_security_group_egress_rule" "public_alb_outbound" {
#   security_group_id = aws_security_group.public_alb.id
#   cidr_ipv4         = "0.0.0.0/0"
#   ip_protocol       = "-1"
# }
#
# resource "aws_vpc_security_group_egress_rule" "internal_alb_outbound" {
#   security_group_id = aws_security_group.internal_alb.id
#   cidr_ipv4         = "0.0.0.0/0"
#   ip_protocol       = "-1"
# }

resource "aws_vpc_security_group_egress_rule" "frontend_outbound" {
  security_group_id = aws_security_group.frontend_ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "backend_outbound" {
  security_group_id = aws_security_group.backend_ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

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
# --------------------------------------------------
# BASTION SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "bastion" {
  name        = "${var.project_name}-bastion-sg"
  description = "SSH access to Bastion from administrator IP"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-bastion-sg"
  }
}

# Allow SSH from your public IP only.

resource "aws_vpc_security_group_ingress_rule" "bastion_ssh" {
  security_group_id = aws_security_group.bastion.id

  description = "SSH from administrator public IP"
  cidr_ipv4   = var.ssh_allowed_cidr

  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

# Allow Bastion to SSH into frontend private instances.

resource "aws_vpc_security_group_ingress_rule" "frontend_ssh_from_bastion" {
  security_group_id = aws_security_group.frontend_ec2.id

  referenced_security_group_id = aws_security_group.bastion.id

  description = "SSH from Bastion"
  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

# Allow Bastion to SSH into backend private instances.

resource "aws_vpc_security_group_ingress_rule" "backend_ssh_from_bastion" {
  security_group_id = aws_security_group.backend_ec2.id

  referenced_security_group_id = aws_security_group.bastion.id

  description = "SSH from Bastion"
  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

# Bastion outbound traffic (AWS APIs, package installs, and private subnet SSH).

resource "aws_vpc_security_group_egress_rule" "bastion_outbound" {
  security_group_id = aws_security_group.bastion.id

  description = "Allow Bastion outbound traffic to VPC instances and AWS APIs"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

# --------------------------------------------------
# PROMETHEUS SG & SCRAPE RULES (COMMENTED OUT — REPLACED BY CLOUDWATCH)
# --------------------------------------------------
# resource "aws_security_group" "monitoring_ec2" {
#   name        = "${var.project_name}-monitoring-ec2-sg"
#   description = "Prometheus and Grafana monitoring instance"
#   vpc_id      = var.vpc_id
#
#   tags = {
#     Name = "${var.project_name}-monitoring-ec2-sg"
#   }
# }
#
# resource "aws_vpc_security_group_ingress_rule" "frontend_node_exporter" {
#   security_group_id            = aws_security_group.frontend_ec2.id
#   referenced_security_group_id = aws_security_group.monitoring_ec2.id
#   from_port                    = 9100
#   to_port                      = 9100
#   ip_protocol                  = "tcp"
# }
#
# # Node Exporter metrics from backend instances
# resource "aws_vpc_security_group_ingress_rule" "backend_node_exporter" {
#   security_group_id            = aws_security_group.backend_ec2.id
#   referenced_security_group_id = aws_security_group.monitoring_ec2.id
#   from_port                    = 9100
#   to_port                      = 9100
#   ip_protocol                  = "tcp"
# }
#
# # Spring Boot Actuator Prometheus metrics
# resource "aws_vpc_security_group_ingress_rule" "backend_prometheus_metrics" {
#   security_group_id            = aws_security_group.backend_ec2.id
#   referenced_security_group_id = aws_security_group.monitoring_ec2.id
#   from_port                    = 8081
#   to_port                      = 8081
#   ip_protocol                  = "tcp"
# }
# resource "aws_vpc_security_group_egress_rule" "monitoring_outbound" {
#   security_group_id = aws_security_group.monitoring_ec2.id
#   description       = "Allow Prometheus outbound traffic to VPC targets and AWS APIs"
#   cidr_ipv4         = "0.0.0.0/0"
#   ip_protocol       = "-1"
# }

# --------------------------------------------------
# GRAFANA SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "grafana_ec2" {
  name        = "${var.project_name}-grafana-ec2-sg"
  description = "Dedicated Grafana monitoring dashboard instance"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-grafana-ec2-sg"
  }
}

# resource "aws_vpc_security_group_ingress_rule" "prometheus_from_grafana" {
#   security_group_id            = aws_security_group.monitoring_ec2.id
#   referenced_security_group_id = aws_security_group.grafana_ec2.id
#   description                  = "Allow Grafana instance to query Prometheus"
#   from_port                    = 9090
#   to_port                      = 9090
#   ip_protocol                  = "tcp"
# }
#
# resource "aws_vpc_security_group_ingress_rule" "prometheus_from_bastion" {
#   security_group_id            = aws_security_group.monitoring_ec2.id
#   referenced_security_group_id = aws_security_group.bastion.id
#   description                  = "Allow Bastion diagnostics against Prometheus"
#   from_port                    = 9090
#   to_port                      = 9090
#   ip_protocol                  = "tcp"
# }

resource "aws_vpc_security_group_ingress_rule" "grafana_from_bastion" {
  security_group_id            = aws_security_group.grafana_ec2.id
  referenced_security_group_id = aws_security_group.bastion.id
  description                  = "Allow Bastion SSH tunnel access to Grafana UI"
  from_port                    = 3000
  to_port                      = 3000
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "grafana_outbound" {
  security_group_id = aws_security_group.grafana_ec2.id
  description       = "Allow Grafana outbound traffic to Prometheus and AWS APIs"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# resource "aws_vpc_security_group_ingress_rule" "ssm_from_monitoring" {
#   security_group_id            = aws_security_group.ssm_endpoint.id
#   referenced_security_group_id = aws_security_group.monitoring_ec2.id
#   description                  = "Allow Prometheus EC2 to reach SSM VPC endpoints"
#   from_port                    = 443
#   to_port                      = 443
#   ip_protocol                  = "tcp"
# }

resource "aws_vpc_security_group_ingress_rule" "ssm_from_grafana" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.grafana_ec2.id
  description                  = "Allow Grafana EC2 to reach SSM VPC endpoints"
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "bastion_grafana_ui" {
  security_group_id = aws_security_group.bastion.id
  description       = "Allow Grafana UI via Bastion reverse proxy from admin IP"
  cidr_ipv4         = var.ssh_allowed_cidr
  from_port         = 3000
  to_port           = 3000
  ip_protocol       = "tcp"
}