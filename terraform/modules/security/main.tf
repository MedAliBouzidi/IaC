locals {
  name = "${var.project_name}-${var.environment}"
}

# --- ALB Security Group ---
resource "aws_security_group" "alb" {
  name        = "${local.name}-sg-alb"
  description = "Security group for FixMyCity Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name}-sg-alb"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow inbound HTTP from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow inbound HTTPS from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_all" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow all outbound traffic from ALB"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# --- ECS Security Group ---
resource "aws_security_group" "ecs_instances" {
  name        = "${local.name}-sg-ecs-instances"
  description = "Security group for FixMyCity ECS instances"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name}-sg-ecs-instances"
  }
}

resource "aws_vpc_security_group_ingress_rule" "ecs_from_alb" {
  security_group_id            = aws_security_group.ecs_instances.id
  description                  = "ALB to dynamic host ports"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 32768
  to_port                      = 65535
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "ecs_all" {
  security_group_id = aws_security_group.ecs_instances.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# --- Database Security Group ---
resource "aws_security_group" "database" {
  name        = "${local.name}-sg-database"
  description = "Security group for FixMyCity RDS MySQL database"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name}-sg-database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_ecs" {
  security_group_id            = aws_security_group.database.id
  description                  = "Allow inbound MySQL on port 3306 from ECS instances only"
  referenced_security_group_id = aws_security_group.ecs_instances.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "database_all" {
  security_group_id = aws_security_group.database.id
  description       = "Allow outbound traffic from database"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
