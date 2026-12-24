# ALB Module (`modules/alb`)

## Overview

The **ALB Module** deploys an internet-facing AWS Application Load Balancer (ALB) across public subnets, serving as the central traffic ingress point for FixMyCity. It implements path-based routing to decouple the frontend presentation layer from the backend API services.

## Architecture & Routing Rules

```text
HTTP Request (Port 80)
         │
         ▼
┌─────────────────────────────────┐
│     FixMyCity ALB Listener      │
└─────────────────────────────────┘
         │
         ├────────────────────────┬────────────────────────┐
         │ (Path matches /api/*)  │ (Default /*)           │
         ▼ (Priority 10)          ▼ (Default Action)       │
┌─────────────────────────┐      ┌─────────────────────────┐
│  tg-backend (Port 4000) │      │ tg-frontend (Port 3000) │
└─────────────────────────┘      └─────────────────────────┘
         │                                │
         ▼                                ▼
   Backend Tasks                    Frontend Tasks
```

### Target Groups & Health Checks

- **Target Type**: `instance` (EC2 container host mapping).
- **Frontend Target Group (`tg-frontend`)**: Port 3000, HTTP health check on path `/` (matcher `200-399`).
- **Backend Target Group (`tg-backend`)**: Port 4000, HTTP health check on path `/` (matcher `200-399`).
- Health check paths are parameterizable (`var.frontend_health_check_path`, `var.backend_health_check_path`) for seamless transition to production health endpoints (e.g. `/api/health`).

## Learner Lab Notes & Bucket Policy Dependency

> [!IMPORTANT]
> **ALB Access Logging Validation**:
> When access logs are enabled, AWS ALB immediately performs an API check validating that the destination S3 bucket has permissions allowing log delivery (`data.aws_elb_service_account`). If the archives bucket policy is not yet active, ALB creation fails immediately.
> The ALB resource enforces an explicit `depends_on = [var.archives_bucket_policy_dependency]` to guarantee strict creation ordering.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_lb.main` | Resource | Internet-facing Application Load Balancer |
| `aws_lb_target_group.frontend` | Resource | Target group routing to frontend containers on port 3000 |
| `aws_lb_target_group.backend` | Resource | Target group routing to backend containers on port 4000 |
| `aws_lb_listener.http` | Resource | HTTP Port 80 listener with default frontend forward |
| `aws_lb_listener_rule.backend_api`| Resource | Priority 10 rule routing `/api/*` to backend target group |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `vpc_id` | `string` | - | yes | VPC ID |
| `public_subnet_ids` | `list(string)` | - | yes | List of public subnet IDs for ALB placement |
| `alb_security_group_id` | `string` | - | yes | Security group ID for ALB |
| `archives_bucket_name` | `string` | - | yes | Destination bucket name for access logs |
| `archives_bucket_policy_dependency` | `any` | `null` | no | Token ensuring archives bucket policy is active |
| `frontend_health_check_path` | `string` | `"/"` | no | Health check path for frontend |
| `backend_health_check_path` | `string` | `"/"` | no | Health check path for backend |
| `target_type` | `string` | `"ip"` | no | Target type for target groups (`ip` for Fargate, `instance` for EC2) |
| `idle_timeout` | `number` | `120` | no | Connection idle timeout in seconds (kept >25s for SSE `/api/v1/notifications/stream`) |

## Outputs

| Name | Description |
|:---|:---|
| `alb_id` | ALB identifier |
| `alb_arn` | ALB ARN |
| `alb_arn_suffix` | ALB ARN suffix (used for CloudWatch alarms) |
| `alb_dns_name` | Public DNS name of the ALB |
| `frontend_target_group_arn` | Frontend target group ARN |
| `frontend_target_group_arn_suffix` | Frontend target group ARN suffix |
| `backend_target_group_arn` | Backend target group ARN |
| `backend_target_group_arn_suffix` | Backend target group ARN suffix |
| `http_listener_arn` | Port 80 listener ARN |
| `backend_listener_rule_arn` | Listener rule ARN for `/api/*` |

## Usage Example

```hcl
module "alb" {
  source = "../../modules/alb"

  project_name                      = "fixmycity"
  environment                       = "dev"
  vpc_id                            = module.networking.vpc_id
  public_subnet_ids                 = module.networking.public_subnet_ids
  alb_security_group_id             = module.security.alb_security_group_id
  archives_bucket_name              = module.storage.archives_bucket_name
  archives_bucket_policy_dependency = module.storage.archives_bucket_policy_dependency
}
```
