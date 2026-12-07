locals {
  name = "${var.project_name}-${var.environment}"
}

# --- CloudWatch Log Groups for ECS Tasks ---
resource "aws_cloudwatch_log_group" "frontend" {
  name              = var.frontend_log_group_name
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${local.name}-log-group-frontend"
  }
}

resource "aws_cloudwatch_log_group" "backend" {
  name              = var.backend_log_group_name
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${local.name}-log-group-backend"
  }
}

# --- SNS Topics ---
resource "aws_sns_topic" "ops_alerts" {
  name = "${local.name}-ops-alerts"

  tags = {
    Name = "${local.name}-ops-alerts"
  }
}

resource "aws_sns_topic" "app_events" {
  name = "${local.name}-app-events"

  tags = {
    Name = "${local.name}-app-events"
  }
}

# --- SNS Topic Email Subscriptions ---
# Note: AWS SNS email subscriptions require manual confirmation by clicking
# the confirmation link sent to var.alert_email before alerts are received.
resource "aws_sns_topic_subscription" "ops_alerts_email" {
  topic_arn = aws_sns_topic.ops_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_sns_topic_subscription" "app_events_email" {
  topic_arn = aws_sns_topic.app_events.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ==============================================================================
# CloudWatch Metric Alarms (All notify ops-alerts SNS topic)
# ==============================================================================

# 1. RDS CPU Utilization > 80%
resource "aws_cloudwatch_metric_alarm" "rds_high_cpu" {
  alarm_name          = "${local.name}-rds-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Triggers when RDS MySQL instance CPU utilization exceeds 80% over 10 minutes"
  alarm_actions       = [aws_sns_topic.ops_alerts.arn]

  dimensions = {
    DBInstanceIdentifier = var.db_instance_id
  }

  tags = {
    Name = "${local.name}-alarm-rds-high-cpu"
  }
}

# 2. ALB HTTPCode_ELB_5XX_Count
resource "aws_cloudwatch_metric_alarm" "alb_high_5xx" {
  alarm_name          = "${local.name}-alb-high-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_ELB_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "Triggers when ALB generates more than 10 5XX server errors in a 5-minute period"
  alarm_actions       = [aws_sns_topic.ops_alerts.arn]

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
  }

  tags = {
    Name = "${local.name}-alarm-alb-high-5xx"
  }
}

# 3. UnHealthyHostCount for Frontend Target Group
resource "aws_cloudwatch_metric_alarm" "tg_frontend_unhealthy" {
  alarm_name          = "${local.name}-tg-frontend-unhealthy-hosts"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  alarm_description   = "Triggers when frontend target group has 1 or more unhealthy instances"
  alarm_actions       = [aws_sns_topic.ops_alerts.arn]

  dimensions = {
    TargetGroup  = var.frontend_target_group_arn_suffix
    LoadBalancer = var.alb_arn_suffix
  }

  tags = {
    Name = "${local.name}-alarm-tg-frontend-unhealthy"
  }
}

# 4. UnHealthyHostCount for Backend Target Group
resource "aws_cloudwatch_metric_alarm" "tg_backend_unhealthy" {
  alarm_name          = "${local.name}-tg-backend-unhealthy-hosts"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  alarm_description   = "Triggers when backend target group has 1 or more unhealthy instances"
  alarm_actions       = [aws_sns_topic.ops_alerts.arn]

  dimensions = {
    TargetGroup  = var.backend_target_group_arn_suffix
    LoadBalancer = var.alb_arn_suffix
  }

  tags = {
    Name = "${local.name}-alarm-tg-backend-unhealthy"
  }
}
