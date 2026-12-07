# Monitoring Module (`modules/monitoring`)

## Overview

The **Monitoring Module** implements observability, alerting, and telemetry for FixMyCity. It configures centralized CloudWatch log groups for ECS container stdout/stderr streams, sets up Amazon SNS notification topics, and attaches proactive metric alarms to detect database saturation, load balancer server errors, and unhealthy container instances.

## Observability Architecture

### 1. CloudWatch Log Groups
- `/ecs/fixmycity-frontend`: Stores logs from frontend Apache/React containers.
- `/ecs/fixmycity-backend`: Stores logs from backend Node.js/Python API containers.
- Retention is set to 7 days (`var.log_retention_days`) to control storage costs.

### 2. Alerting & Notification Pipeline (SNS)
- **`fixmycity-dev-ops-alerts`**: Receives all CloudWatch alarm notifications (DB CPU, ALB 5xx, unhealthy hosts).
- **`fixmycity-dev-app-events`**: Dedicated topic for critical application-level events (e.g. citizen issue submissions).
- **Email Subscriptions**: Both topics subscribe `var.alert_email`.

> [!NOTE]
> **Manual Email Confirmation**:
> Amazon SNS requires explicit manual confirmation. AWS dispatches a verification email with a "Confirm subscription" link to `var.alert_email`. Notifications will not be delivered until this confirmation link is clicked.

### 3. Metric Alarms

| Alarm Name | Namespace / Metric | Threshold | Evaluation | Action Target |
|:---|:---|:---:|:---:|:---|
| `rds_high_cpu` | `AWS/RDS` / `CPUUtilization` | > 80% | 2 periods of 5 min | `ops-alerts` SNS |
| `alb_high_5xx` | `AWS/ApplicationELB` / `HTTPCode_ELB_5XX_Count` | > 10 | 1 period of 5 min | `ops-alerts` SNS |
| `tg_frontend_unhealthy` | `AWS/ApplicationELB` / `UnHealthyHostCount` | >= 1 | 2 periods of 1 min | `ops-alerts` SNS |
| `tg_backend_unhealthy` | `AWS/ApplicationELB` / `UnHealthyHostCount` | >= 1 | 2 periods of 1 min | `ops-alerts` SNS |

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_cloudwatch_log_group.frontend` | Resource | Log group for frontend container logs |
| `aws_cloudwatch_log_group.backend` | Resource | Log group for backend container logs |
| `aws_sns_topic.ops_alerts` | Resource | SNS topic for infrastructure alarms |
| `aws_sns_topic.app_events` | Resource | SNS topic for application-level events |
| `aws_sns_topic_subscription.ops_alerts_email` | Resource | Email subscription for ops alerts |
| `aws_sns_topic_subscription.app_events_email` | Resource | Email subscription for app events |
| `aws_cloudwatch_metric_alarm.rds_high_cpu` | Resource | Alarm on high RDS CPU |
| `aws_cloudwatch_metric_alarm.alb_high_5xx` | Resource | Alarm on ALB 5xx errors |
| `aws_cloudwatch_metric_alarm.tg_frontend_unhealthy` | Resource | Alarm on frontend unhealthy hosts |
| `aws_cloudwatch_metric_alarm.tg_backend_unhealthy` | Resource | Alarm on backend unhealthy hosts |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `alert_email` | `string` | - | yes | Destination email for alarm notifications |
| `db_instance_id` | `string` | - | yes | RDS DB identifier for CPU alarm |
| `alb_arn_suffix` | `string` | - | yes | ALB ARN suffix for CloudWatch dimensions |
| `frontend_target_group_arn_suffix` | `string` | - | yes | Frontend target group ARN suffix |
| `backend_target_group_arn_suffix` | `string` | - | yes | Backend target group ARN suffix |
| `log_retention_days` | `number` | `7` | no | Retention period in days for log groups |
| `frontend_log_group_name` | `string` | `"/ecs/fixmycity-frontend"` | no | Frontend log group name |
| `backend_log_group_name` | `string` | `"/ecs/fixmycity-backend"` | no | Backend log group name |

## Outputs

| Name | Description |
|:---|:---|
| `ops_alerts_topic_arn` | ARN of the ops-alerts SNS topic |
| `app_events_topic_arn` | ARN of the app-events SNS topic |
| `frontend_log_group_name` | Name of the frontend CloudWatch log group |
| `frontend_log_group_arn` | ARN of the frontend CloudWatch log group |
| `backend_log_group_name` | Name of the backend CloudWatch log group |
| `backend_log_group_arn` | ARN of the backend CloudWatch log group |

## Usage Example

```hcl
module "monitoring" {
  source = "../../modules/monitoring"

  project_name                     = "fixmycity"
  environment                      = "dev"
  alert_email                      = "devops-alerts@example.com"
  db_instance_id                   = module.database.db_instance_id
  alb_arn_suffix                   = module.alb.alb_arn_suffix
  frontend_target_group_arn_suffix = module.alb.frontend_target_group_arn_suffix
  backend_target_group_arn_suffix  = module.alb.backend_target_group_arn_suffix
}
```
