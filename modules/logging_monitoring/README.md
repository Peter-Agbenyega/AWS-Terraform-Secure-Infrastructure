# logging_monitoring Module

Terraform module that provisions a comprehensive, defense-in-depth logging and monitoring stack for an AWS account. All major services are individually toggle-able via boolean input variables.

## What It Creates

| Service | Toggle Variable | Notes |
|---|---|---|
| AWS CloudTrail | `enable_cloudtrail` | Multi-region, log file validation, KMS-encrypted, ships to CloudWatch Logs |
| AWS Config | `enable_config` | Full recorder + delivery channel + NIST 800-53 conformance pack |
| Amazon GuardDuty | `enable_guardduty` | S3 protection enabled |
| AWS Security Hub | `enable_security_hub` | NIST 800-53 v5 and CIS AWS Foundations v1.4 standards |
| CloudWatch Alarms | (follows `enable_cloudtrail`) | 11 metric filters and alarms covering CIS benchmark controls |
| SNS Security Alerts Topic | always | Receives all CloudWatch alarm notifications |

### CloudWatch Alarms (CIS Benchmark Aligned)

1. Root account usage
2. Console sign-in failures (threshold: 3)
3. IAM policy changes
4. CloudTrail configuration changes
5. S3 bucket policy changes
6. Security group changes
7. Network ACL (NACL) changes
8. Network gateway changes
9. Route table changes
10. VPC changes
11. Unauthorized API calls (threshold: 5)

## Usage

```hcl
module "logging_monitoring" {
  source = "./modules/logging_monitoring"

  project_name     = "myproject"
  environment      = "prod"

  enable_cloudtrail   = true
  enable_config       = true
  enable_guardduty    = true
  enable_security_hub = true

  cloudtrail_s3_bucket_name = module.s3_secure.cloudtrail_bucket_name
  cloudtrail_kms_key_arn    = module.kms.cloudtrail_key_arn
  log_group_kms_key_arn     = module.kms.cloudwatch_key_arn

  alert_email = "security@example.com"
}
```

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `project_name` | `string` | required | Project name prefix for all resources |
| `environment` | `string` | required | Deployment environment (dev/staging/prod) |
| `enable_cloudtrail` | `bool` | required | Enable CloudTrail trail |
| `enable_config` | `bool` | required | Enable AWS Config |
| `enable_guardduty` | `bool` | required | Enable GuardDuty |
| `enable_security_hub` | `bool` | `true` | Enable Security Hub |
| `cloudtrail_s3_bucket_name` | `string` | required | S3 bucket for CloudTrail logs |
| `cloudtrail_kms_key_arn` | `string` | required | KMS key ARN for CloudTrail encryption |
| `log_group_kms_key_arn` | `string` | required | KMS key ARN for CloudWatch Log Group encryption |
| `alert_email` | `string` | `""` | Email for SNS alert subscriptions (manual confirmation required) |

## Outputs

| Name | Description |
|---|---|
| `cloudtrail_arn` | ARN of the CloudTrail trail |
| `config_recorder_id` | ID of the AWS Config recorder |
| `guardduty_detector_id` | ID of the GuardDuty detector |
| `security_hub_arn` | ARN / ID of the Security Hub account resource |
| `sns_topic_arn` | ARN of the SNS security alerts topic |
| `cloudwatch_log_group_name` | Name of the CloudTrail CloudWatch Log Group |

## SNS Email Subscription

Email subscriptions must be confirmed by the recipient. After apply, subscribe an address with:

```hcl
resource "aws_sns_topic_subscription" "security_alerts_email" {
  topic_arn = module.logging_monitoring.sns_topic_arn
  protocol  = "email"
  endpoint  = "security@example.com"
}
```

Or via AWS CLI:

```bash
aws sns subscribe \
  --topic-arn "<sns_topic_arn output>" \
  --protocol email \
  --notification-endpoint security@example.com
```

## Requirements

| Tool | Version |
|---|---|
| Terraform | >= 1.6.0 |
| AWS Provider | >= 5.40.0 |

## IAM Permissions

The module creates two IAM roles:

- **CloudTrail → CloudWatch Logs** (`cloudtrail-cw-logs`): allows `logs:CreateLogStream` and `logs:PutLogEvents` on the module's log group.
- **AWS Config** (`config-role`): attaches the AWS-managed `AWS_ConfigRole` policy.

## Notes

- The NIST 800-53 conformance pack resource (`aws_config_conformance_pack`) uses a placeholder template. Replace `template_body` with `template_s3_uri` pointing to the AWS-managed S3 template for your region to deploy the full pack.
- Security Hub standards ARNs are region-specific. The module automatically resolves the current region via a `data.aws_region` data source.
- All resources are tagged with `Project`, `Environment`, `ManagedBy`, and `Module` tags.
