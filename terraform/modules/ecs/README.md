# ECS Module (`modules/ecs`)

## Overview

The **ECS Module** provisions the container compute infrastructure for FixMyCity using Amazon Elastic Container Service (ECS) backed by an Amazon EC2 Auto Scaling Group (ASG). It registers EC2 container hosts, deploys containerized tasks with environment configurations and secrets injected from SSM Parameter Store, and binds services to the Application Load Balancer.

## Architecture & Compute Topology

```text
Private App Subnet 1 (AZ-A)       Private App Subnet 2 (AZ-B)
┌───────────────────────────┐    ┌───────────────────────────┐
│ EC2 Instance 1 (t3.medium)│    │ EC2 Instance 2 (t3.medium)│
│  ├── Frontend (Port 3000) │    │  ├── Frontend (Port 3000) │
│  └── Backend  (Port 4000) │    │  └── Backend  (Port 4000) │
└───────────────────────────┘    └───────────────────────────┘
```

- **Cluster**: `fixmycity-dev-cluster` (Amazon ECS).
- **Host Instances**: 2x `t3.medium` instances managed by an Auto Scaling Group across the two private application subnets.
- **AMI**: Amazon ECS-optimized Amazon Linux 2023 (`/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id`).
- **User Data**: Registers host instances into the cluster via `echo "ECS_CLUSTER=${cluster_name}" >> /etc/ecs/ecs.config`.
- **Security Groups**: Container hosts attach both `fixmycity-sg-frontend` and `fixmycity-sg-backend`.

## Learner Lab Constraints & Workarounds

> [!IMPORTANT]
> **Zero IAM Resource Creation & LabRole Reuse**:
> - AWS Learner Lab accounts prohibit creating IAM roles or instance profiles (`iam:CreateRole`, `iam:CreateInstanceProfile` are denied).
> - The launch template attaches the pre-existing `LabInstanceProfile` using its ARN (`data.aws_iam_instance_profile.lab.arn`).
> - Both ECS task definitions use `data.aws_iam_role.lab.arn` (`LabRole`) for both `execution_role_arn` and `task_role_arn`.

> [!WARNING]
> **Instance Type SCP Restriction**:
> - AWS Learner Lab Organizations SCP denies launching instances larger than `t3.medium`. Specifying `t3.xlarge` triggers:
>   `AccessDenied: You are not authorized to use launch template: lt-xxxx`.
> - `instance_type` is strictly set to `t3.medium`.

- **EC2 Launch Type with Bridge Networking**:
  Compute runs on EC2 instances using `bridge` network mode.
- **Port Mapping (`containerPort:hostPort`)**:
  - **Frontend Task**: Next.js listens on port 3000. Maps `containerPort: 3000` to `hostPort: 3000`.
  - **Backend Task**: NestJS listens on port 4000. Maps `containerPort: 4000` to `hostPort: 4000`.
  - In `aws_ecs_service.load_balancer`, `container_port` is 3000 (frontend) and 4000 (backend).
- **Rolling Updates Without Spare Capacity**:
  - `deployment_minimum_healthy_percent = 50` and `deployment_maximum_percent = 100` allows ECS to replace tasks sequentially in-place on the existing 2 EC2 instances without requiring spare compute nodes or colliding on static host ports.
  - `deployment_circuit_breaker { enable = true, rollback = true }` enables automated rollback within 2–3 minutes if a deployment fails.
  - `health_check_grace_period_seconds = 120` provides startup buffer for container initialization and database connection establishment.
- **Application Environment & Secret Injection**:
  - `DATABASE_SYNCHRONIZE = "true"`: Automatically synchronizes the TypeORM schema upon boot on fresh RDS MySQL instances.
  - `AWS_S3_BUCKET_NAME`: Configured for S3 reachability checks performed by `health.service.js`.
  - `NEXT_PUBLIC_API_URL`: Configured on frontend to target `http://${alb_dns_name}/api/v1`.
  - Database credentials (`DATABASE_*` and legacy `DB_*` aliases) are injected via SSM parameter ARNs.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_ecs_cluster.main` | Resource | ECS container orchestration cluster |
| `aws_launch_template.ecs_ec2` | Resource | EC2 Launch Template with ECS user data and `LabInstanceProfile` ARN |
| `aws_autoscaling_group.ecs` | Resource | Auto Scaling Group managing 2 EC2 container host instances |
| `aws_ecs_task_definition.frontend` | Resource | Frontend task definition with `bridge` networking |
| `aws_ecs_task_definition.backend` | Resource | Backend task definition with SSM secrets injection |
| `aws_ecs_service.frontend` | Resource | ECS service binding frontend tasks to ALB port 3000 |
| `aws_ecs_service.backend` | Resource | ECS service binding backend tasks to ALB port 4000 |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `aws_region` | `string` | - | yes | AWS region |
| `app_subnet_ids` | `list(string)` | - | yes | Private application subnet IDs for ASG |
| `frontend_security_group_id` | `string` | - | yes | Security group ID for frontend tier |
| `backend_security_group_id` | `string` | - | yes | Security group ID for backend tier |
| `frontend_target_group_arn` | `string` | - | yes | ALB target group ARN for frontend |
| `backend_target_group_arn` | `string` | - | yes | ALB target group ARN for backend |
| `frontend_image` | `string` | `"httpd:alpine"`| no | Container image for frontend task |
| `backend_image` | `string` | `"httpd:alpine"`| no | Container image for backend task |
| `instance_type` | `string` | `"t3.medium"` | no | EC2 instance type for host nodes (max `t3.medium` in lab) |
| `frontend_container_port` | `number` | `3000` | no | Port frontend container listens on |
| `backend_container_port` | `number` | `4000` | no | Port backend container listens on |
| `db_ssm_parameter_arns` | `map(string)` | - | yes | Map of SSM parameter ARNs for database secrets |
| `frontend_log_group_name` | `string` | `"/ecs/fixmycity-frontend"` | no | CloudWatch log group for frontend |
| `backend_log_group_name` | `string` | `"/ecs/fixmycity-backend"` | no | CloudWatch log group for backend |
| `alb_listener_rule_dependency` | `any` | `null` | no | Dependency ensuring listener rules exist |
| `alb_dns_name` | `string` | `""` | no | ALB DNS name for frontend API routing and backend CORS |
| `media_bucket_name` | `string` | `""` | no | S3 media bucket name for backend upload and health checks |
| `app_events_topic_arn` | `string` | `""` | no | SNS Topic ARN for app events |
| `jwt_secret` | `string` | `...` | no | JWT secret for auth |
| `database_synchronize` | `string` | `"true"` | no | Whether TypeORM synchronizes schema on boot |
| `task_cpu` | `string` | `"256"` | no | Task CPU units |
| `task_memory` | `string` | `"768"` | no | Task memory in MiB |

## Outputs

| Name | Description |
|:---|:---|
| `ecs_cluster_name` | Name of the ECS cluster |
| `ecs_cluster_arn` | ARN of the ECS cluster |
| `frontend_service_name` | Name of the frontend ECS service |
| `backend_service_name` | Name of the backend ECS service |
| `asg_name` | Name of the EC2 Auto Scaling Group |
