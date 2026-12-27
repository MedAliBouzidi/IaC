variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "aws_region" {
  description = "AWS region for log configuration and provider calls"
  type        = string
}

variable "app_subnet_ids" {
  description = "Private application subnet IDs for EC2 Auto Scaling Group"
  type        = list(string)
}

# variable "frontend_security_group_id" {
#   description = "Security group ID for frontend tier"
#   type        = string
# }

# variable "backend_security_group_id" {
#   description = "Security group ID for backend tier"
#   type        = string
# }

variable "ecr_frontend_repository_name" {
  description = "The name of the frontend ECR repository"
  type        = string
}

variable "ecr_backend_repository_name" {
  description = "The name of the backend ECR repository"
  type        = string
}

variable "ecs_security_group_id" {
  description = "Security group ID for ecs instance"
  type        = string
}

variable "frontend_target_group_arn" {
  description = "ARN of the frontend ALB target group"
  type        = string
}

variable "backend_target_group_arn" {
  description = "ARN of the backend ALB target group"
  type        = string
}

variable "frontend_image" {
  description = "Container image for frontend task (defaults to httpd:alpine placeholder)"
  type        = string
  default     = "httpd:alpine"
}

variable "backend_image" {
  description = "Container image for backend task (defaults to httpd:alpine placeholder)"
  type        = string
  default     = "httpd:alpine"
}

variable "frontend_container_port" {
  description = "Port the frontend container listens on inside the container"
  type        = number
  default     = 3000
}

variable "backend_container_port" {
  description = "Port the backend container listens on inside the container"
  type        = number
  default     = 4000
}

variable "instance_type" {
  description = "EC2 instance type for container hosts (Learner Lab limit: t3.medium)"
  type        = string
  default     = "t3.medium"
}

variable "db_ssm_parameter_arns" {
  description = "Map of SSM parameter ARNs for database secrets injection"
  type        = map(string)
}

variable "frontend_log_group_name" {
  description = "CloudWatch log group name for frontend container logs"
  type        = string
  default     = "/ecs/fixmycity-frontend"
}

variable "backend_log_group_name" {
  description = "CloudWatch log group name for backend container logs"
  type        = string
  default     = "/ecs/fixmycity-backend"
}

variable "alb_listener_rule_dependency" {
  description = "Dependency on ALB listener rule to ensure routing is in place before services start"
  type        = any
  default     = null
}

variable "alb_dns_name" {
  description = "Application Load Balancer DNS name for CORS and API URL configuration"
  type        = string
  default     = ""
}

variable "media_bucket_name" {
  description = "S3 media bucket name for backend upload and health checks"
  type        = string
  default     = ""
}

variable "app_events_topic_arn" {
  description = "SNS Topic ARN for application events notification"
  type        = string
  default     = ""
}

variable "jwt_secret" {
  description = "JWT secret for application authentication"
  type        = string
  default     = "fixmycity-dev-jwt-super-secret-key-32chars"
}

variable "database_synchronize" {
  description = "Whether TypeORM should synchronize database schema on startup"
  type        = string
  default     = "true"
}

variable "task_cpu" {
  description = "Task-level CPU units (e.g. 512 for 0.5 vCPU)"
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Task-level memory in MiB (e.g. 1024 for 1 GB)"
  type        = string
  default     = "1024"
}
