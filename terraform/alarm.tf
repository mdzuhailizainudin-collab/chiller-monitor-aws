variable "alert_email" {
  type = string
}

# Where alerts are sent
resource "aws_sns_topic" "alerts" {
  name = "chiller-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Count log lines containing CHILLER_FAULT
resource "aws_cloudwatch_log_metric_filter" "fault" {
  name           = "chiller-fault-filter"
  log_group_name = aws_cloudwatch_log_group.app.name
  pattern        = "CHILLER_FAULT"

  metric_transformation {
    name      = "ChillerFaultCount"
    namespace = "ChillerMonitor"
    value     = "1"
  }
}

# Alarm: 1 or more faults in a minute -> email
resource "aws_cloudwatch_metric_alarm" "fault" {
  alarm_name          = "chiller-fault-alarm"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ChillerFaultCount"
  namespace           = "ChillerMonitor"
  period              = 60
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
