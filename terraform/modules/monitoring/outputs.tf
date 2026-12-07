output "ops_alerts_topic_arn" {
  description = "The ARN of the ops-alerts SNS topic"
  value       = aws_sns_topic.ops_alerts.arn
}

output "app_events_topic_arn" {
  description = "The ARN of the app-events SNS topic"
  value       = aws_sns_topic.app_events.arn
}

output "frontend_log_group_name" {
  description = "The name of the CloudWatch log group for frontend tasks"
  value       = aws_cloudwatch_log_group.frontend.name
}

output "frontend_log_group_arn" {
  description = "The ARN of the CloudWatch log group for frontend tasks"
  value       = aws_cloudwatch_log_group.frontend.arn
}

output "backend_log_group_name" {
  description = "The name of the CloudWatch log group for backend tasks"
  value       = aws_cloudwatch_log_group.backend.name
}

output "backend_log_group_arn" {
  description = "The ARN of the CloudWatch log group for backend tasks"
  value       = aws_cloudwatch_log_group.backend.arn
}
