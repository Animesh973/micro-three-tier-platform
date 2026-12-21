mock_provider "aws" {}

run "frontend_and_backend_are_separated" {
  command = plan

  variables {
    project_name       = "veridox-dev"
    vpc_id             = "vpc-1234567890"
    public_subnet_ids  = ["subnet-1234567890", "subnet-0987654321"]
    private_subnet_ids = ["subnet-0987654321", "subnet-1234567890"]
    public_alb_sg_id   = "sg-public-alb"
    internal_alb_sg_id = "sg-internal-alb"
  }

  assert {
    condition     = aws_lb_target_group.backend.stickiness[0].enabled == true
    error_message = "Backend target group must enable ALB sticky sessions."
  }

  assert {
    condition     = aws_lb_target_group.frontend.health_check[0].path == "/health"
    error_message = "Frontend target group must use the frontend health endpoint."
  }

  assert {
    condition     = aws_lb_target_group.frontend.port == 80
    error_message = "Frontend target group must receive HTTP traffic on port 80."
  }

  assert {
    condition     = aws_lb_target_group.backend.health_check[0].path == "/actuator/health"
    error_message = "Backend target group must use the backend health endpoint."
  }

  assert {
    condition     = aws_lb_target_group.backend.port == 8081
    error_message = "Backend target group must receive application traffic on port 8081."
  }

  assert {
    condition     = aws_lb.public.internal == false && aws_lb.internal.internal == true
    error_message = "Only the frontend ALB should be public; the backend ALB must be internal."
  }
}
