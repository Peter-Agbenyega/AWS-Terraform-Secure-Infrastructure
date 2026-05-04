variable "project_name" {
  description = "Name of the project. Used as a prefix in resource naming and tagging."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "deletion_window_in_days" {
  description = "Number of days to wait before permanently deleting a KMS key after it is scheduled for deletion. Must be between 7 and 30."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30 inclusive."
  }
}

variable "key_domains" {
  description = "List of data-domain names for which dedicated customer-managed KMS keys will be created. Supported values that receive scoped service-principal grants: s3, ebs, cloudwatch_logs, cloudtrail."
  type        = list(string)
  default     = ["s3", "ebs", "cloudwatch_logs", "cloudtrail"]
}
