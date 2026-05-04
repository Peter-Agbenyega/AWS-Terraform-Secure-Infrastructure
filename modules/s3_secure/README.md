# s3_secure

Terraform module that provisions a set of security-hardened S3 buckets, one per declared `bucket_purpose`.

## Features

- **Unique names** — a `random_id` suffix prevents global naming collisions.
- **No public access** — all four public-access-block settings are enforced.
- **ACLs disabled** — `BucketOwnerEnforced` ownership control removes legacy ACL support.
- **SSE-KMS encryption** — customer-managed KMS key with bucket key enabled to reduce API call costs.
- **Versioning** — enabled on all buckets.
- **Lifecycle tiering** — objects transition to STANDARD_IA (30 days), then GLACIER (90 days); noncurrent versions expire after 365 days.
- **Access logging** — all buckets log to the designated log bucket; the log bucket itself is exempt to avoid a circular reference.
- **Secure bucket policies**:
  - Deny any request made over plain HTTP (`aws:SecureTransport = false`).
  - Deny `PutObject` requests that do not specify `aws:kms` as the server-side encryption algorithm.

## Usage

```hcl
module "s3_secure" {
  source = "./modules/s3_secure"

  project_name = "myapp"
  environment  = "prod"
  kms_key_arn  = module.kms.key_arn

  # Optional overrides
  bucket_purposes    = ["app-data", "logs", "cloudtrail"]
  log_bucket_purpose = "logs"
}
```

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `project_name` | `string` | — | Project name prefix for all bucket names. |
| `environment` | `string` | — | Deployment environment (e.g., `dev`, `prod`). |
| `bucket_purposes` | `list(string)` | `["app-data", "logs", "cloudtrail"]` | List of bucket purposes; one bucket is created per entry. |
| `kms_key_arn` | `string` | — | ARN of the KMS key used for SSE-KMS encryption. |
| `log_bucket_purpose` | `string` | `"logs"` | Which purpose bucket receives access logs. Must exist in `bucket_purposes`. |

## Outputs

| Name | Description |
|------|-------------|
| `bucket_names` | Map of purpose → bucket name. |
| `bucket_arns` | Map of purpose → bucket ARN. |
| `bucket_ids` | Map of purpose → bucket ID. |

## Requirements

| Tool | Version |
|------|---------|
| Terraform | >= 1.6.0 |
| AWS provider | >= 5.40.0 |
| Random provider | >= 3.6.0 |
