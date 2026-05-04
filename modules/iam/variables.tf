variable "project_name" {
  description = "Name of the project used to prefix and identify resources."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "s3_bucket_arns" {
  description = "List of S3 bucket ARNs the EC2 instance profile role is permitted to read from and write to."
  type        = list(string)
}

variable "kms_key_arns" {
  description = "List of KMS key ARNs the EC2 instance profile role is permitted to use for decryption and data key generation."
  type        = list(string)
}

variable "github_org" {
  description = "GitHub organisation name used to scope the OIDC trust for the CI/CD role. Leave empty to skip OIDC provider and CI/CD role creation."
  type        = string
  default     = ""
}

variable "github_repo" {
  description = "GitHub repository name (without the org prefix) used to scope the OIDC trust for the CI/CD role."
  type        = string
  default     = ""
}
