locals {
  name       = "${var.project_name}-${var.environment}"
  ssm_prefix = "/${var.project_name}/${var.environment}/notifications"
}

# ==============================================================================
# Amazon SQS Queues for In-App Notifications
# ==============================================================================

resource "aws_sqs_queue" "notifications_dlq" {
  name                      = "${local.name}-notifications-dlq"
  message_retention_seconds = 1209600 # 14 days

  tags = {
    Name = "${local.name}-notifications-dlq"
  }
}

resource "aws_sqs_queue" "notifications" {
  name                       = "${local.name}-notifications"
  receive_wait_time_seconds  = 20     # Long polling
  visibility_timeout_seconds = 60     # 60s processing window
  message_retention_seconds  = 345600 # 4 days

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.notifications_dlq.arn
    maxReceiveCount     = 5
  })

  tags = {
    Name = "${local.name}-notifications"
  }
}

# ==============================================================================
# SSM Parameter Store Discovery & Secrets
# overwrite = true prevents ParameterAlreadyExists on partial Learner Lab applies
# ==============================================================================

resource "aws_ssm_parameter" "sqs_queue_url" {
  name        = "${local.ssm_prefix}/sqs-queue-url"
  description = "SQS Standard Queue URL for FixMyCity in-app notifications"
  type        = "String"
  value       = aws_sqs_queue.notifications.url
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-sqs-queue-url"
  }
}

resource "aws_ssm_parameter" "vapid_public_key" {
  name        = "${local.ssm_prefix}/vapid-public-key"
  description = "Web Push VAPID public key for FixMyCity notifications"
  type        = "String"
  value       = var.vapid_public_key
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-vapid-public-key"
  }
}

resource "aws_ssm_parameter" "vapid_private_key" {
  name        = "${local.ssm_prefix}/vapid-private-key"
  description = "Web Push VAPID private key for FixMyCity notifications"
  type        = "SecureString"
  value       = var.vapid_private_key
  overwrite   = true

  tags = {
    Name = "${local.name}-ssm-vapid-private-key"
  }
}
