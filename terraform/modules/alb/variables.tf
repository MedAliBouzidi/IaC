variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for internet-facing ALB"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group ID for the ALB"
  type        = string
}

variable "archives_bucket_name" {
  description = "Name of the archives S3 bucket for ALB access logs"
  type        = string
}

variable "archives_bucket_policy_dependency" {
  description = "Dependency to ensure the archives bucket policy is applied before ALB validates access logging"
  type        = any
  default     = null
}

variable "frontend_health_check_path" {
  description = "Health check path for the frontend target group"
  type        = string
  default     = "/"
}

variable "backend_health_check_path" {
  description = "Health check path for the backend target group"
  type        = string
  default     = "/"
}

variable "target_type" {
  description = "Target type for ALB target groups ('instance' for EC2 bridge mode, 'ip' for Fargate/awsvpc mode)"
  type        = string
  default     = "instance"
}

variable "idle_timeout" {
  description = "ALB connection idle timeout in seconds (must exceed 25s SSE heartbeat for /api/v1/notifications/stream)"
  type        = number
  default     = 120
}
