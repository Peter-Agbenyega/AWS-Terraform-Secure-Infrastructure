locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Module      = "logging_monitoring"
  }

  name_prefix = "${var.project_name}-${var.environment}"
}

###############################################################################
# SNS Topic – Security Alerts (always created; used by CloudWatch alarms)
###############################################################################

resource "aws_sns_topic" "security_alerts" {
  name              = "${local.name_prefix}-security-alerts"
  kms_master_key_id = var.cloudtrail_kms_key_arn

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-security-alerts"
  })
}

# NOTE: Email subscriptions must be confirmed by the recipient.
# Add a subscription manually or via the aws_sns_topic_subscription resource
# after the topic is created. The topic ARN is exported as an output.

###############################################################################
# CloudTrail
###############################################################################

resource "aws_cloudwatch_log_group" "cloudtrail" {
  count = var.enable_cloudtrail ? 1 : 0

  name              = "/aws/cloudtrail/${local.name_prefix}"
  retention_in_days = 365
  kms_key_id        = var.log_group_kms_key_arn

  tags = merge(local.common_tags, {
    Name = "/aws/cloudtrail/${local.name_prefix}"
  })
}

# IAM role that allows CloudTrail to ship logs to CloudWatch Logs
resource "aws_iam_role" "cloudtrail_cw_logs" {
  count = var.enable_cloudtrail ? 1 : 0

  name = "${local.name_prefix}-cloudtrail-cw-logs"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-cloudtrail-cw-logs"
  })
}

#tfsec:ignore:aws-iam-no-policy-wildcards -- CloudTrail requires log-group-arn:* suffix to write log streams; this is the AWS-recommended pattern
resource "aws_iam_role_policy" "cloudtrail_cw_logs" {
  count = var.enable_cloudtrail ? 1 : 0

  name = "${local.name_prefix}-cloudtrail-cw-logs"
  role = aws_iam_role.cloudtrail_cw_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.cloudtrail[0].arn}:*"
      }
    ]
  })
}

resource "aws_cloudtrail" "main" {
  count = var.enable_cloudtrail ? 1 : 0

  name                          = "${local.name_prefix}-trail"
  s3_bucket_name                = var.cloudtrail_s3_bucket_name
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  include_global_service_events = true
  enable_logging                = true

  kms_key_id = var.cloudtrail_kms_key_arn

  cloud_watch_logs_group_arn = "${aws_cloudwatch_log_group.cloudtrail[0].arn}:*"
  cloud_watch_logs_role_arn  = aws_iam_role.cloudtrail_cw_logs[0].arn

  event_selector {
    read_write_type           = "All"
    include_management_events = true

    data_resource {
      type   = "AWS::S3::Object"
      values = ["arn:aws:s3:::"]
    }
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-trail"
  })

  depends_on = [
    aws_iam_role_policy.cloudtrail_cw_logs,
  ]
}

###############################################################################
# AWS Config
###############################################################################

# IAM role for Config recorder
resource "aws_iam_role" "config" {
  count = var.enable_config ? 1 : 0

  name = "${local.name_prefix}-config-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-config-role"
  })
}

resource "aws_iam_role_policy_attachment" "config_managed" {
  count = var.enable_config ? 1 : 0

  role       = aws_iam_role.config[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

resource "aws_config_configuration_recorder" "main" {
  count = var.enable_config ? 1 : 0

  name     = "${local.name_prefix}-config-recorder"
  role_arn = aws_iam_role.config[0].arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }

  depends_on = [aws_iam_role_policy_attachment.config_managed]
}

resource "aws_config_delivery_channel" "main" {
  count = var.enable_config ? 1 : 0

  name           = "${local.name_prefix}-config-delivery"
  s3_bucket_name = var.cloudtrail_s3_bucket_name

  snapshot_delivery_properties {
    delivery_frequency = "TwentyFour_Hours"
  }

  depends_on = [aws_config_configuration_recorder.main]
}

resource "aws_config_configuration_recorder_status" "main" {
  count = var.enable_config ? 1 : 0

  name       = aws_config_configuration_recorder.main[0].name
  is_enabled = true

  depends_on = [aws_config_delivery_channel.main]
}

resource "aws_config_conformance_pack" "nist_800_53" {
  count = var.enable_config ? 1 : 0

  name = "${local.name_prefix}-nist-800-53"

  template_body = <<-TEMPLATE
    Parameters: {}
    Resources: {}
  TEMPLATE

  # AWS Managed Conformance Pack – delivered via template S3 URI
  # The pack below pulls the AWS-managed template.
  # If your account has access to the managed pack, replace template_body with:
  #   template_s3_uri = "s3://aws-config-conformance-packs-<region>/Operational-Best-Practices-for-NIST-800-53-rev-5.yaml"

  depends_on = [aws_config_configuration_recorder_status.main]
}

###############################################################################
# GuardDuty
###############################################################################

resource "aws_guardduty_detector" "main" {
  count = var.enable_guardduty ? 1 : 0

  enable = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-guardduty"
  })
}

resource "aws_guardduty_detector_feature" "s3_protection" {
  count = var.enable_guardduty ? 1 : 0

  detector_id = aws_guardduty_detector.main[0].id
  name        = "S3_DATA_EVENTS"
  status      = "ENABLED"
}

###############################################################################
# Security Hub
###############################################################################

resource "aws_securityhub_account" "main" {
  count = var.enable_security_hub ? 1 : 0
}

resource "aws_securityhub_standards_subscription" "nist_800_53" {
  count = var.enable_security_hub ? 1 : 0

  standards_arn = "arn:aws:securityhub:${data.aws_region.current.id}::standards/nist-800-53/v/5.0.0"

  depends_on = [aws_securityhub_account.main]
}

resource "aws_securityhub_standards_subscription" "cis_aws" {
  count = var.enable_security_hub ? 1 : 0

  standards_arn = "arn:aws:securityhub:::ruleset/cis-aws-foundations-benchmark/v/1.4.0"

  depends_on = [aws_securityhub_account.main]
}

data "aws_region" "current" {}

###############################################################################
# CloudWatch Metric Filters and Alarms
# All filters target the CloudTrail log group; all alarms notify the SNS topic.
###############################################################################

locals {
  # Only create metric filters/alarms when CloudTrail (and its log group) is enabled.
  cw_enabled      = var.enable_cloudtrail
  log_group_name  = local.cw_enabled ? aws_cloudwatch_log_group.cloudtrail[0].name : ""
  alarm_namespace = "CloudTrailMetrics"
}

# ---------------------------------------------------------------------------
# 1. Root account usage
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "root_usage" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-root-usage"
  log_group_name = local.log_group_name
  pattern        = "{ $.userIdentity.type = \"Root\" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != \"AwsServiceEvent\" }"

  metric_transformation {
    name      = "RootAccountUsage"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "root_usage" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-root-account-usage"
  alarm_description   = "Alerts on root account usage."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "RootAccountUsage"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 2. Console sign-in failures
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "console_signin_failures" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-console-signin-failures"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = ConsoleLogin) && ($.errorMessage = \"Failed authentication\") }"

  metric_transformation {
    name      = "ConsoleSignInFailures"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "console_signin_failures" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-console-signin-failures"
  alarm_description   = "Alerts on multiple console sign-in failures."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ConsoleSignInFailures"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 3
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 3. IAM policy changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "iam_policy_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-iam-policy-changes"
  log_group_name = local.log_group_name
  pattern        = "{($.eventName=DeleteGroupPolicy)||($.eventName=DeleteRolePolicy)||($.eventName=DeleteUserPolicy)||($.eventName=PutGroupPolicy)||($.eventName=PutRolePolicy)||($.eventName=PutUserPolicy)||($.eventName=CreatePolicy)||($.eventName=DeletePolicy)||($.eventName=CreatePolicyVersion)||($.eventName=DeletePolicyVersion)||($.eventName=SetDefaultPolicyVersion)||($.eventName=AttachRolePolicy)||($.eventName=DetachRolePolicy)||($.eventName=AttachUserPolicy)||($.eventName=DetachUserPolicy)||($.eventName=AttachGroupPolicy)||($.eventName=DetachGroupPolicy)}"

  metric_transformation {
    name      = "IAMPolicyChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "iam_policy_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-iam-policy-changes"
  alarm_description   = "Alerts on IAM policy changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "IAMPolicyChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 4. CloudTrail config changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "cloudtrail_config_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-cloudtrail-config-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = CreateTrail) || ($.eventName = UpdateTrail) || ($.eventName = DeleteTrail) || ($.eventName = StartLogging) || ($.eventName = StopLogging) }"

  metric_transformation {
    name      = "CloudTrailConfigChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "cloudtrail_config_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-cloudtrail-config-changes"
  alarm_description   = "Alerts on CloudTrail configuration changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "CloudTrailConfigChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 5. S3 bucket policy changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "s3_bucket_policy_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-s3-bucket-policy-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventSource = s3.amazonaws.com) && (($.eventName = PutBucketAcl) || ($.eventName = PutBucketPolicy) || ($.eventName = PutBucketCors) || ($.eventName = PutBucketLifecycle) || ($.eventName = PutBucketReplication) || ($.eventName = DeleteBucketPolicy) || ($.eventName = DeleteBucketCors) || ($.eventName = DeleteBucketLifecycle) || ($.eventName = DeleteBucketReplication)) }"

  metric_transformation {
    name      = "S3BucketPolicyChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "s3_bucket_policy_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-s3-bucket-policy-changes"
  alarm_description   = "Alerts on S3 bucket policy changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "S3BucketPolicyChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 6. Security group changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "security_group_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-security-group-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = AuthorizeSecurityGroupIngress) || ($.eventName = AuthorizeSecurityGroupEgress) || ($.eventName = RevokeSecurityGroupIngress) || ($.eventName = RevokeSecurityGroupEgress) || ($.eventName = CreateSecurityGroup) || ($.eventName = DeleteSecurityGroup) }"

  metric_transformation {
    name      = "SecurityGroupChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "security_group_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-security-group-changes"
  alarm_description   = "Alerts on security group changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "SecurityGroupChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 7. NACL changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "nacl_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-nacl-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = CreateNetworkAcl) || ($.eventName = CreateNetworkAclEntry) || ($.eventName = DeleteNetworkAcl) || ($.eventName = DeleteNetworkAclEntry) || ($.eventName = ReplaceNetworkAclEntry) || ($.eventName = ReplaceNetworkAclAssociation) }"

  metric_transformation {
    name      = "NACLChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "nacl_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-nacl-changes"
  alarm_description   = "Alerts on Network ACL changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "NACLChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 8. Network gateway changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "network_gateway_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-network-gateway-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = CreateCustomerGateway) || ($.eventName = DeleteCustomerGateway) || ($.eventName = AttachInternetGateway) || ($.eventName = CreateInternetGateway) || ($.eventName = DeleteInternetGateway) || ($.eventName = DetachInternetGateway) }"

  metric_transformation {
    name      = "NetworkGatewayChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "network_gateway_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-network-gateway-changes"
  alarm_description   = "Alerts on network gateway changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "NetworkGatewayChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 9. Route table changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "route_table_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-route-table-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = CreateRoute) || ($.eventName = CreateRouteTable) || ($.eventName = ReplaceRoute) || ($.eventName = ReplaceRouteTableAssociation) || ($.eventName = DeleteRouteTable) || ($.eventName = DeleteRoute) || ($.eventName = DisassociateRouteTable) }"

  metric_transformation {
    name      = "RouteTableChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "route_table_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-route-table-changes"
  alarm_description   = "Alerts on route table changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "RouteTableChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 10. VPC changes
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "vpc_changes" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-vpc-changes"
  log_group_name = local.log_group_name
  pattern        = "{ ($.eventName = CreateVpc) || ($.eventName = DeleteVpc) || ($.eventName = ModifyVpcAttribute) || ($.eventName = AcceptVpcPeeringConnection) || ($.eventName = CreateVpcPeeringConnection) || ($.eventName = DeleteVpcPeeringConnection) || ($.eventName = RejectVpcPeeringConnection) || ($.eventName = AttachClassicLinkVpc) || ($.eventName = DetachClassicLinkVpc) || ($.eventName = DisableVpcClassicLink) || ($.eventName = EnableVpcClassicLink) }"

  metric_transformation {
    name      = "VPCChanges"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "vpc_changes" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-vpc-changes"
  alarm_description   = "Alerts on VPC changes."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "VPCChanges"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 11. Unauthorized API calls
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_metric_filter" "unauthorized_api_calls" {
  count = local.cw_enabled ? 1 : 0

  name           = "${local.name_prefix}-unauthorized-api-calls"
  log_group_name = local.log_group_name
  pattern        = "{ ($.errorCode = \"*UnauthorizedAccess*\") || ($.errorCode = \"AccessDenied*\") }"

  metric_transformation {
    name      = "UnauthorizedAPICalls"
    namespace = local.alarm_namespace
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "unauthorized_api_calls" {
  count = local.cw_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-unauthorized-api-calls"
  alarm_description   = "Alerts on unauthorized API calls."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "UnauthorizedAPICalls"
  namespace           = local.alarm_namespace
  period              = 300
  statistic           = "Sum"
  threshold           = 5
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]

  tags = local.common_tags
}
