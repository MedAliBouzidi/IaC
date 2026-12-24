output "sqs_queue_url" {
  description = "URL of the main SQS notifications queue"
  value       = aws_sqs_queue.notifications.url
}

output "sqs_queue_arn" {
  description = "ARN of the main SQS notifications queue"
  value       = aws_sqs_queue.notifications.arn
}

output "sqs_dlq_url" {
  description = "URL of the SQS notifications Dead-Letter Queue"
  value       = aws_sqs_queue.notifications_dlq.url
}

output "sqs_dlq_arn" {
  description = "ARN of the SQS notifications Dead-Letter Queue"
  value       = aws_sqs_queue.notifications_dlq.arn
}

output "ssm_prefix" {
  description = "SSM Parameter Store prefix for notifications configuration"
  value       = local.ssm_prefix
}

output "ssm_parameter_arns" {
  description = "Map of SSM parameter ARNs for notifications secrets and discovery"
  value = {
    sqs_queue_url     = aws_ssm_parameter.sqs_queue_url.arn
    vapid_public_key  = aws_ssm_parameter.vapid_public_key.arn
    vapid_private_key = aws_ssm_parameter.vapid_private_key.arn
  }
}
