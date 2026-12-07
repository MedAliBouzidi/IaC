locals {
  name       = "${var.project_name}-${var.environment}"
  ssm_prefix = "/${var.project_name}/${var.environment}/db"
}

# --- DB Subnet Group ---
resource "aws_db_subnet_group" "main" {
  name        = "${local.name}-db-subnet-group"
  subnet_ids  = var.db_subnet_ids
  description = "Subnet group across private DB subnets for FixMyCity RDS"

  tags = {
    Name = "${local.name}-db-subnet-group"
  }
}

# --- Database Password ---
# Override special characters to exclude '/', '@', '"', and space, which RDS rejects
# resource "random_password" "db_password" {
#   length           = 16
#   special          = true
#   override_special = "!#$%&*()-_=+[]{}<>:?"
# }

# --- RDS MySQL Instance (Learner Lab optimized) ---
resource "aws_db_instance" "main" {
  identifier     = "${local.name}-mysql"
  engine         = "mysql"
  engine_version = "8.0"
  instance_class = var.db_instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"

  db_name  = var.database_name
  username = var.master_username
  # password = random_password.db_password.result
  password = var.master_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.database_security_group_id]

  # Learner Lab constraints: Single-AZ, no Enhanced Monitoring (avoids IAM creation), no backups
  multi_az            = true
  monitoring_interval = 0

  # Automated backups 
  backup_retention_period = 7
  backup_window           = "02:00-03:00"
  maintenance_window      = "sun:03:30-sun:04:30"

  skip_final_snapshot = true
  deletion_protection = false
  apply_immediately   = true
  publicly_accessible = false

  tags = {
    Name = "${local.name}-rds-mysql"
  }
}

# ==============================================================================
# SSM Parameter Store (overwrite = true prevents ParameterAlreadyExists on partial applies)
# ==============================================================================

resource "aws_ssm_parameter" "db_username" {
  name        = "${local.ssm_prefix}/username"
  description = "RDS Master Username for FixMyCity"
  type        = "SecureString"
  value       = var.master_username
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-db-username"
  }
}

resource "aws_ssm_parameter" "db_password" {
  name        = "${local.ssm_prefix}/password"
  description = "RDS Master Password for FixMyCity"
  type        = "SecureString"
  # value       = random_password.db_password.result
  value     = var.master_password
  overwrite = true

  tags = {
    Name = "${local.name}-ssm-db-password"
  }
}

resource "aws_ssm_parameter" "db_host" {
  name        = "${local.ssm_prefix}/host"
  description = "RDS Endpoint Host for FixMyCity"
  type        = "String"
  value       = aws_db_instance.main.address
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-db-host"
  }
}

resource "aws_ssm_parameter" "db_port" {
  name        = "${local.ssm_prefix}/port"
  description = "RDS Endpoint Port for FixMyCity"
  type        = "String"
  value       = tostring(aws_db_instance.main.port)
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-db-port"
  }
}

resource "aws_ssm_parameter" "db_name" {
  name        = "${local.ssm_prefix}/name"
  description = "RDS Database Name for FixMyCity"
  type        = "String"
  value       = aws_db_instance.main.db_name
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-db-name"
  }
}
