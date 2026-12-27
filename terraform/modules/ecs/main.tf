data "external" "ecr_latest" {
  for_each = {
    frontend = var.ecr_frontend_repository_name
    backend  = var.ecr_backend_repository_name
  }

  program = ["bash", "-c", <<-EOT
    if aws ecr describe-images --region ${var.aws_region} --repository-name ${each.value} --image-ids imageTag=latest >/dev/null 2>&1; then
      echo '{"exists":"true"}'
    else
      echo '{"exists":"false"}'
    fi
  EOT
  ]
}

locals {
  name = "${var.project_name}-${var.environment}"

  frontend_has_image = data.external.ecr_latest["frontend"].result.exists == "true"
  backend_has_image  = data.external.ecr_latest["backend"].result.exists == "true"

  frontend_image = local.frontend_has_image ? "${var.ecr_frontend_repository_name}:latest" : var.frontend_image
  backend_image  = local.backend_has_image ? "${var.ecr_backend_repository_name}:latest" : var.backend_image
}

# ==============================================================================
# Learner Lab IAM & AMI Data Sources
# Learner Lab rules strictly forbid aws_iam_role, aws_iam_policy, and aws_iam_instance_profile.
# We must consume the pre-existing LabRole and LabInstanceProfile.
# ==============================================================================

data "aws_iam_role" "lab" {
  name = "LabRole"
}

data "aws_iam_instance_profile" "lab" {
  name = "LabInstanceProfile"
}

# ECS-Optimized Amazon Linux 2023 AMI
data "aws_ssm_parameter" "ecs_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
}

# --- ECS Cluster ---
resource "aws_ecs_cluster" "main" {
  name = "${local.name}-cluster"

  tags = {
    Name = "${local.name}-ecs-cluster"
  }
}

# --- EC2 Launch Template for ECS Container Instances ---
resource "aws_launch_template" "ecs_ec2" {
  name_prefix   = "${local.name}-ecs-lt-"
  image_id      = data.aws_ssm_parameter.ecs_ami.value
  instance_type = var.instance_type

  iam_instance_profile {
    arn = data.aws_iam_instance_profile.lab.arn
  }

  vpc_security_group_ids = [
    # var.frontend_security_group_id,
    # var.backend_security_group_id
    var.ecs_security_group_id
  ]

  # ECS agent registration user data
  user_data = base64encode(<<-EOF
    #!/bin/bash
    echo "ECS_CLUSTER=${aws_ecs_cluster.main.name}" >> /etc/ecs/ecs.config
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${local.name}-ecs-node"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# --- Auto Scaling Group across Private App Subnets ---
resource "aws_autoscaling_group" "ecs" {
  name_prefix         = "${local.name}-ecs-asg-"
  vpc_zone_identifier = var.app_subnet_ids
  min_size            = 2
  max_size            = 4
  desired_capacity    = 2

  launch_template {
    id      = aws_launch_template.ecs_ec2.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${local.name}-ecs-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "AmazonECSManaged"
    value               = "true"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ==============================================================================
# ECS Task Definitions (EC2 launch type, bridge network mode)
# Frontend listens on port 3000, Backend listens on port 4000
# ==============================================================================

resource "aws_ecs_task_definition" "frontend" {
  family                   = "${local.name}-frontend"
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  cpu                      = var.task_cpu
  memory                   = var.task_memory

  execution_role_arn = data.aws_iam_role.lab.arn
  task_role_arn      = data.aws_iam_role.lab.arn

  container_definitions = jsonencode([
    {
      name      = "frontend"
      image     = var.frontend_image
      essential = true
      command   = var.frontend_image == "httpd:alpine" ? ["/bin/sh", "-c", "sed -i 's/Listen 80/Listen ${var.frontend_container_port}/' /usr/local/apache2/conf/httpd.conf && httpd-foreground"] : null
      portMappings = [
        {
          containerPort = var.frontend_container_port
          hostPort      = 0 # 3000
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "PORT"
          value = tostring(var.frontend_container_port)
        },
        {
          name  = "NODE_ENV"
          value = "production"
        },
        {
          name  = "NEXT_PUBLIC_API_URL"
          value = var.alb_dns_name != "" ? "http://${var.alb_dns_name}/api/v1" : ""
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = var.frontend_log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "frontend"
        }
      }
    }
  ])

  tags = {
    Name = "${local.name}-td-frontend"
  }
}

resource "aws_ecs_task_definition" "backend" {
  family                   = "${local.name}-backend"
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  cpu                      = var.task_cpu
  memory                   = var.task_memory

  execution_role_arn = data.aws_iam_role.lab.arn
  task_role_arn      = data.aws_iam_role.lab.arn

  container_definitions = jsonencode([
    {
      name      = "backend"
      image     = var.backend_image
      essential = true
      command   = var.backend_image == "httpd:alpine" ? ["/bin/sh", "-c", "sed -i 's/Listen 80/Listen ${var.backend_container_port}/' /usr/local/apache2/conf/httpd.conf && mkdir -p /usr/local/apache2/htdocs/api/v1 && echo '{\"status\":\"UP\"}' > /usr/local/apache2/htdocs/api/v1/health && httpd-foreground"] : null
      portMappings = [
        {
          containerPort = var.backend_container_port
          hostPort      = 0 # 4000
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "PORT"
          value = tostring(var.backend_container_port)
        },
        {
          name  = "NODE_ENV"
          value = "production"
        },
        {
          name  = "AWS_REGION"
          value = var.aws_region
        },
        {
          name  = "DATABASE_SYNCHRONIZE"
          value = var.database_synchronize
        },
        {
          name  = "AWS_S3_BUCKET_NAME"
          value = var.media_bucket_name
        },
        {
          name  = "AWS_SNS_TOPIC_ARN"
          value = var.app_events_topic_arn
        },
        {
          name  = "JWT_SECRET"
          value = var.jwt_secret
        },
        {
          name  = "CORS_ORIGIN"
          value = var.alb_dns_name != "" ? "http://${var.alb_dns_name}" : "*"
        },
        {
          name  = "AWS_ALB_DNS_NAME"
          value = var.alb_dns_name
        }
      ]
      secrets = [
        {
          name      = "DATABASE_USER"
          valueFrom = var.db_ssm_parameter_arns["username"]
        },
        {
          name      = "DATABASE_PASSWORD"
          valueFrom = var.db_ssm_parameter_arns["password"]
        },
        {
          name      = "DATABASE_HOST"
          valueFrom = var.db_ssm_parameter_arns["host"]
        },
        {
          name      = "DATABASE_PORT"
          valueFrom = var.db_ssm_parameter_arns["port"]
        },
        {
          name      = "DATABASE_NAME"
          valueFrom = var.db_ssm_parameter_arns["name"]
        },
        {
          name      = "DB_USERNAME"
          valueFrom = var.db_ssm_parameter_arns["username"]
        },
        {
          name      = "DB_PASSWORD"
          valueFrom = var.db_ssm_parameter_arns["password"]
        },
        {
          name      = "DB_HOST"
          valueFrom = var.db_ssm_parameter_arns["host"]
        },
        {
          name      = "DB_PORT"
          valueFrom = var.db_ssm_parameter_arns["port"]
        },
        {
          name      = "DB_NAME"
          valueFrom = var.db_ssm_parameter_arns["name"]
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = var.backend_log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "backend"
        }
      }
    }
  ])

  tags = {
    Name = "${local.name}-td-backend"
  }
}

# ==============================================================================
# ECS Services (Attached to ALB target groups)
# ==============================================================================

resource "aws_ecs_service" "frontend" {
  name            = "${local.name}-frontend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.frontend.arn
  desired_count   = 2
  launch_type     = "EC2"

  # Sequential in-place task replacement without port conflicts
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  health_check_grace_period_seconds  = 35
  force_new_deployment               = true

  # Spread 1 task per EC2 instance across Availability Zones
  ordered_placement_strategy {
    type  = "spread"
    field = "attribute:ecs.availability-zone"
  }

  ordered_placement_strategy {
    type  = "spread"
    field = "instanceId"
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  load_balancer {
    target_group_arn = var.frontend_target_group_arn
    container_name   = "frontend"
    container_port   = var.frontend_container_port
  }

  tags = {
    Name = "${local.name}-ecs-service-frontend"
  }

  depends_on = [
    var.alb_listener_rule_dependency,
    aws_autoscaling_group.ecs
  ]

  lifecycle {
    ignore_changes = [task_definition]
  }
}

resource "aws_ecs_service" "backend" {
  name            = "${local.name}-backend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.backend.arn
  desired_count   = 2
  launch_type     = "EC2"

  # Sequential in-place task replacement without port conflicts
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  health_check_grace_period_seconds  = 35
  force_new_deployment               = true

  # Spread 1 task per EC2 instance across Availability Zones
  ordered_placement_strategy {
    type  = "spread"
    field = "attribute:ecs.availability-zone"
  }

  ordered_placement_strategy {
    type  = "spread"
    field = "instanceId"
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  load_balancer {
    target_group_arn = var.backend_target_group_arn
    container_name   = "backend"
    container_port   = var.backend_container_port
  }

  tags = {
    Name = "${local.name}-ecs-service-backend"
  }

  depends_on = [
    var.alb_listener_rule_dependency,
    aws_autoscaling_group.ecs
  ]

  lifecycle {
    ignore_changes = [task_definition]
  }
}
