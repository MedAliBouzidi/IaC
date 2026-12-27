output "frontend_repository_url" {
  description = "The URL of the frontend ECR repository"
  value       = aws_ecr_repository.frontend.repository_url
}

output "frontend_repository_arn" {
  description = "The ARN of the frontend ECR repository"
  value       = aws_ecr_repository.frontend.arn
}

output "backend_repository_url" {
  description = "The URL of the backend ECR repository"
  value       = aws_ecr_repository.backend.repository_url
}

output "backend_repository_arn" {
  description = "The ARN of the backend ECR repository"
  value       = aws_ecr_repository.backend.arn
}

output "ecr_frontend_repository_name" {
  description = "The name of the frontend ECR repository"
  value       = aws_ecr_repository.frontend.name
}

output "ecr_backend_repository_name" {
  description = "The name of the backend ECR repository"
  value       = aws_ecr_repository.backend.name
}
