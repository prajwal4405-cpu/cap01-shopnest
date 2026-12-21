resource "aws_sns_topic" "alerts" {
  name = "${local.prefix}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email # confirm the subscription e-mail!
}

# idor_probe metric filter -> alarm >= 20 in 5 min -> SNS
resource "aws_cloudwatch_log_metric_filter" "idor" {
  name           = "${local.prefix}-idor-probe"
  log_group_name = aws_cloudwatch_log_group.app.name
  pattern        = "{ $.event = \"idor_probe\" }" # JSON logs (LOG_FORMAT=json)

  metric_transformation {
    name          = "IdorProbeCount"
    namespace     = "ShopNest/${local.prefix}"
    value         = "1"
    default_value = "0"
  }
}

resource "aws_cloudwatch_metric_alarm" "idor" {
  alarm_name          = "${local.prefix}-idor-probe-spike"
  alarm_description   = "IDOR probes >= 20 in 5 minutes"
  namespace           = "ShopNest/${local.prefix}"
  metric_name         = "IdorProbeCount"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 20
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  alarm_name          = "${local.prefix}-unhealthy-hosts"
  alarm_description   = "UnHealthyHostCount >= 1"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  dimensions = {
    TargetGroup  = aws_lb_target_group.app.arn_suffix
    LoadBalancer = aws_lb.app.arn_suffix
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "target_5xx" {
  alarm_name          = "${local.prefix}-target-5xx"
  alarm_description   = "Target 5XX responses >= 5 in 1 minute"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_Target_5XX_Count"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  dimensions = {
    LoadBalancer = aws_lb.app.arn_suffix
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
}

# Two saved Logs Insights queries (copies also in observability/)
resource "aws_cloudwatch_query_definition" "idor" {
  name            = "${local.prefix}/idor-probes"
  log_group_names = [aws_cloudwatch_log_group.app.name]
  query_string    = <<-Q
    fields @timestamp, @message
    | filter event = "idor_probe"
    | sort @timestamp desc
    | limit 50
  Q
}

resource "aws_cloudwatch_query_definition" "errors" {
  name            = "${local.prefix}/errors-and-key-unavailable"
  log_group_names = [aws_cloudwatch_log_group.app.name]
  query_string    = <<-Q
    fields @timestamp, @message
    | filter @message like /KEY_UNAVAILABLE|ERROR|error/
    | sort @timestamp desc
    | limit 100
  Q
}
