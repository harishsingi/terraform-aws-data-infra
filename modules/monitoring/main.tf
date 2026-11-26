# ---------------------------------------------------------------------------
# Monitoring: one SNS topic for all alarms, plus alarms for the three
# failure modes that matter most — Lambda errors, crawler failures, and
# Athena spend approaching the workgroup budget.
# ---------------------------------------------------------------------------

resource "aws_sns_topic" "alarms" {
  name = "${var.name_prefix}-alarms"

  tags = var.tags
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alarm_email != "" ? 1 : 0

  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.name_prefix}-lambda-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Ingestion validator Lambda errored"
  alarm_actions       = [aws_sns_topic.alarms.arn]

  dimensions = {
    FunctionName = var.lambda_function_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "lambda_throttles" {
  alarm_name          = "${var.name_prefix}-lambda-throttles"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Throttles"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Ingestion validator Lambda throttled — landing files may be backing up"
  alarm_actions       = [aws_sns_topic.alarms.arn]

  dimensions = {
    FunctionName = var.lambda_function_name
  }

  tags = var.tags
}

# Glue crawlers do not publish a failure metric, so catch failures with an
# EventBridge rule on the crawler state-change event instead.
resource "aws_cloudwatch_event_rule" "glue_crawler_failed" {
  name        = "${var.name_prefix}-glue-crawler-failed"
  description = "Fires when the curated-zone Glue crawler fails"

  event_pattern = jsonencode({
    source      = ["aws.glue"]
    detail-type = ["Glue Crawler State Change"]
    detail = {
      crawlerName = [var.glue_crawler_name]
      state       = ["Failed"]
    }
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "glue_crawler_failed" {
  rule      = aws_cloudwatch_event_rule.glue_crawler_failed.name
  target_id = "sns"
  arn       = aws_sns_topic.alarms.arn
}

resource "aws_sns_topic_policy" "alarms" {
  arn = aws_sns_topic.alarms.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = aws_sns_topic.alarms.arn
    }]
  })
}

# Athena publishes ProcessedBytes per workgroup. Alarm at 80% of the
# workgroup budget so a runaway query pattern is visible before the
# per-query cutoff starts cancelling work.
resource "aws_cloudwatch_metric_alarm" "athena_bytes_scanned" {
  alarm_name          = "${var.name_prefix}-athena-bytes-scanned"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ProcessedBytes"
  namespace           = "AWS/Athena"
  period              = 3600
  statistic           = "Sum"
  threshold           = var.athena_bytes_scanned_cutoff * 0.8
  alarm_description   = "Athena bytes scanned approaching the workgroup budget"
  alarm_actions       = [aws_sns_topic.alarms.arn]

  dimensions = {
    WorkGroup = var.athena_workgroup_name
  }

  tags = var.tags
}
