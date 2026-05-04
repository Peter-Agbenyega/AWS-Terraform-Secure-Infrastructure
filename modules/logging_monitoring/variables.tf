variable "project_name" {
  description = "Name of the project, used as a prefix for resource names."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "enable_cloudtrail" {
  description = "Whether to enable AWS CloudTrail."
  type        = bool
}

variable "enable_config" {
  description = "Whether to enable AWS Config."
  type        = bool
}

variable "enable_guardduty" {
  description = "Whether to enable Amazon GuardDuty."
  type        = bool
}

variable "enable_security_hub" {
  description = "Whether to enable AWS Security Hub."
  type        = bool
  default     = true
}

variable "cloudtrail_s3_bucket_name" {
  description = "Name of the S3 bucket to which CloudTrail delivers log files."
  type        = string
}

variable "cloudtrail_kms_key_arn" {
  description = "ARN of the KMS key used to encrypt CloudTrail log files."
  type        = string
}

variable "log_group_kms_key_arn" {
  description = "ARN of the KMS key used to encrypt the CloudWatch Log Group for CloudTrail."
  type        = string
}

variable "alert_email" {
  description = "Email address to receive security alert notifications via SNS. Leave empty to skip email subscription (manual step)."
  type        = string
  default     = ""
}
