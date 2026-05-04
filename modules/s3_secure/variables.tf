variable "project_name" {
  description = "The name of the project. Used as a prefix in all bucket names."
  type        = string
}

variable "environment" {
  description = "The deployment environment (e.g., dev, staging, prod)."
  type        = string
}

variable "bucket_purposes" {
  description = "List of bucket purpose suffixes. A separate S3 bucket is created for each entry."
  type        = list(string)
  default     = ["app-data", "logs", "cloudtrail"]
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used for S3 server-side encryption (SSE-KMS)."
  type        = string
}

variable "log_bucket_purpose" {
  description = "The purpose string identifying which bucket receives S3 access logs. Must exist in bucket_purposes. The log bucket itself will not have logging enabled to avoid a circular reference."
  type        = string
  default     = "logs"
}
