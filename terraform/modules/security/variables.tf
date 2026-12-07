variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC where security groups will be created"
  type        = string
}
