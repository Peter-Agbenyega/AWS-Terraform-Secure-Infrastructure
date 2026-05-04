# IAM Module

Terraform module that provisions the foundational IAM resources for the project, covering least-privilege role definitions, account-wide security controls, and CI/CD identity federation.

## Resources created

| Resource | Conditional |
|---|---|
| EC2 instance profile role + instance profile | Always |
| AmazonSSMManagedInstanceCore policy attachment | Always |
| Custom inline policy (S3, KMS, CloudWatch) | Always |
| GitHub Actions OIDC provider | `var.github_org != ""` |
| CI/CD deployment role + Terraform inline policy | `var.github_org != ""` |
| Account password policy | Always |
| IAM Access Analyzer (ACCOUNT scope) | Always |
| Human-user permissions boundary policy | Always |

## Usage

```hcl
module "iam" {
  source = "./modules/iam"

  project_name   = "myapp"
  environment    = "prod"
  s3_bucket_arns = [module.s3.bucket_arn, "${module.s3.bucket_arn}/*"]
  kms_key_arns   = [module.kms.key_arn]

  # Optional — omit to skip OIDC provider and CI/CD role creation.
  github_org  = "my-github-org"
  github_repo = "my-repo"
}
```

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `project_name` | `string` | — | Project name used as a resource name prefix |
| `environment` | `string` | — | Deployment environment (e.g. `prod`) |
| `s3_bucket_arns` | `list(string)` | — | S3 bucket ARNs granted to the EC2 role and CI/CD role |
| `kms_key_arns` | `list(string)` | — | KMS key ARNs granted to the EC2 role for decrypt and data-key generation |
| `github_org` | `string` | `""` | GitHub org — leave empty to disable OIDC provider and CI/CD role |
| `github_repo` | `string` | `""` | GitHub repo name (without org prefix) scoping the OIDC trust |

## Outputs

| Name | Description |
|---|---|
| `role_arns` | Map with keys `ec2_instance_profile` and `ci_cd_role` (empty string when OIDC is disabled) |
| `instance_profile_name` | Name of the EC2 instance profile |
| `instance_profile_arn` | ARN of the EC2 instance profile |
| `password_policy_configured` | `true` once the account password policy has been applied |
| `access_analyzer_arn` | ARN of the IAM Access Analyzer |
| `permissions_boundary_arn` | ARN of the human-user permissions boundary policy |

## Design notes

- The EC2 role uses `AmazonSSMManagedInstanceCore` so that Session Manager can be used for shell access instead of inbound SSH.
- The GitHub OIDC trust is scoped to `repo:<org>/<repo>:*` to prevent token substitution from other repositories in the same organisation.
- The permissions boundary explicitly denies `iam:CreateAccessKey` and `iam:CreateUser` to enforce programmatic access through short-lived credentials only.
- `cloudwatch:PutMetricData` cannot be restricted to specific resources (IAM limitation); all other permissions are scoped to the supplied ARNs.

## Requirements

| Name | Version |
|---|---|
| Terraform | >= 1.6.0 |
| AWS provider | >= 5.40.0 |
