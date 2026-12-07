variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "db_subnet_ids" {
  description = "List of database private subnet IDs for DB subnet group"
  type        = list(string)
}

variable "database_security_group_id" {
  description = "The security group ID for the RDS MySQL instance"
  type        = string
}

variable "db_instance_class" {
  description = "The compute and memory capacity of the RDS instance (Learner Lab: micro to large)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Allocated storage in GiB (gp3, Learner Lab limit: under 100 GiB)"
  type        = number
  default     = 20
}

variable "database_name" {
  description = "Name of the initial database to create"
  type        = string
  default     = "fixmycity"
}

variable "master_username" {
  description = "Master username for RDS MySQL"
  type        = string
  default     = "admin"
}

variable "master_password" {
  description = "Master password for RDS MySQL"
  type        = string
  default     = "password"
}
