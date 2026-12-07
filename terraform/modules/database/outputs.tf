output "db_instance_id" {
  description = "The RDS instance identifier"
  value       = aws_db_instance.main.identifier
}

output "db_endpoint" {
  description = "The connection endpoint in host:port format"
  value       = aws_db_instance.main.endpoint
}

output "db_host" {
  description = "The connection host address of the RDS instance"
  value       = aws_db_instance.main.address
}

output "db_port" {
  description = "The database connection port"
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "The database name"
  value       = aws_db_instance.main.db_name
}

output "ssm_parameter_arns" {
  description = "Map of SSM parameter ARNs for database connection details"
  value = {
    username = aws_ssm_parameter.db_username.arn
    password = aws_ssm_parameter.db_password.arn
    host     = aws_ssm_parameter.db_host.arn
    port     = aws_ssm_parameter.db_port.arn
    name     = aws_ssm_parameter.db_name.arn
  }
}

output "ssm_prefix" {
  description = "Prefix for the database SSM parameters"
  value       = local.ssm_prefix
}
