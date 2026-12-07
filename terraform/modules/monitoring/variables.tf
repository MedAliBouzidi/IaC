variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "alert_email" {
  description = "Email address for CloudWatch alarm notifications (requires manual confirmation via email)"
  type        = string
}

variable "db_instance_id" {
  description = "RDS DB instance identifier for CPUUtilization alarm"
  type        = string
}

variable "alb_arn_suffix" {
  description = "Application Load Balancer ARN suffix for ALB metric alarms"
  type        = string
}

variable "frontend_target_group_arn_suffix" {
  description = "Frontend target group ARN suffix for UnHealthyHostCount alarm"
  type        = string
}

variable "backend_target_group_arn_suffix" {
  description = "Backend target group ARN suffix for UnHealthyHostCount alarm"
  type        = string
}

variable "log_retention_days" {
  description = "Retention period in days for CloudWatch log groups"
  type        = number
  default     = 7
}

variable "frontend_log_group_name" {
  description = "Log group name for ECS frontend task"
  type        = string
  default     = "/ecs/fixmycity-frontend"
}

variable "backend_log_group_name" {
  description = "Log group name for ECS backend task"
  type        = string
  default     = "/ecs/fixmycity-backend"
}
