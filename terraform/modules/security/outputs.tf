output "alb_security_group_id" {
  description = "The ID of the ALB security group"
  value       = aws_security_group.alb.id
}

# output "frontend_security_group_id" {
#   description = "The ID of the frontend security group"
#   value       = aws_security_group.frontend.id
# }

# output "backend_security_group_id" {
#   description = "The ID of the backend security group"
#   value       = aws_security_group.backend.id
# }

output "ecs_security_group_id" {
  description = "The ID of the ECS security group"
  value       = aws_security_group.ecs_instances.id
}

output "database_security_group_id" {
  description = "The ID of the database security group"
  value       = aws_security_group.database.id
}
