output "cloudtrail_arn" {
  description = "ARN of the CloudTrail trail. Empty string when enable_cloudtrail is false."
  value       = var.enable_cloudtrail ? aws_cloudtrail.main[0].arn : ""
}

output "config_recorder_id" {
  description = "ID of the AWS Config configuration recorder. Empty string when enable_config is false."
  value       = var.enable_config ? aws_config_configuration_recorder.main[0].id : ""
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector. Empty string when enable_guardduty is false."
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].id : ""
}

output "security_hub_arn" {
  description = "ARN of the Security Hub account resource. Empty string when enable_security_hub is false."
  value       = var.enable_security_hub ? aws_securityhub_account.main[0].id : ""
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic used for security alerts. Subscribe an email address (or other endpoint) manually or via aws_sns_topic_subscription."
  value       = aws_sns_topic.security_alerts.arn
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch Log Group receiving CloudTrail events. Empty string when enable_cloudtrail is false."
  value       = var.enable_cloudtrail ? aws_cloudwatch_log_group.cloudtrail[0].name : ""
}
