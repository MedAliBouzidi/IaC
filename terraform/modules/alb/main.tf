locals {
  name = "${var.project_name}-${var.environment}"
}

# --- Application Load Balancer ---
# Learner Lab requirement:
# ALB access logging validates bucket permissions upon creation.
# ALB must explicitly depend on the archives bucket policy to prevent validation failure.
resource "aws_lb" "main" {
  name               = "${local.name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_security_group_id]
  subnets            = var.public_subnet_ids
  idle_timeout       = var.idle_timeout

  access_logs {
    bucket  = var.archives_bucket_name
    prefix  = "alb"
    enabled = true
  }

  tags = {
    Name = "${local.name}-alb"
  }

  depends_on = [var.archives_bucket_policy_dependency]
}

# --- Frontend Target Group (Port 3000) ---
resource "aws_lb_target_group" "frontend" {
  name                 = "${local.name}-tg-frontend"
  port                 = 3000
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = var.target_type
  deregistration_delay = 90

  health_check {
    enabled             = true
    path                = var.frontend_health_check_path
    port                = "traffic-port"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${local.name}-tg-frontend"
  }
}

# --- Backend Target Group (Port 4000) ---
resource "aws_lb_target_group" "backend" {
  name                 = "${local.name}-tg-backend"
  port                 = 4000
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = var.target_type
  deregistration_delay = 90

  health_check {
    enabled             = true
    path                = var.backend_health_check_path
    port                = "traffic-port"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${local.name}-tg-backend"
  }
}

# --- HTTP Port 80 Listener (Default action forwards to Frontend) ---
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }

  tags = {
    Name = "${local.name}-alb-listener-http"
  }
}

# --- Listener Rule: /api/* routes to Backend Target Group ---
resource "aws_lb_listener_rule" "backend_api" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend.arn
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }

  tags = {
    Name = "${local.name}-rule-api"
  }
}
