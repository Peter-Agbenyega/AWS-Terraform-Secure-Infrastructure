# modules/kms

Creates one customer-managed AWS KMS key (and a matching alias) per data domain. Each key has automatic annual rotation enabled and a least-privilege key policy that:

- Grants the AWS account root full administrative access.
- Allows IAM-delegated key usage (encrypt / decrypt / re-encrypt / generate data key) scoped to the owning account.
- Issues a service-principal grant scoped by `kms:ViaService` for the AWS service that corresponds to the domain (where a mapping exists).

## Supported data domains and their service principals

| Domain            | AWS service principal                              |
|-------------------|----------------------------------------------------|
| `s3`              | `s3.<region>.amazonaws.com`                        |
| `ebs`             | `ec2.amazonaws.com`                                |
| `cloudwatch_logs` | `logs.<region>.amazonaws.com`                      |
| `cloudtrail`      | `cloudtrail.amazonaws.com`                         |

Custom domain names are accepted; they receive root + IAM grants only (no service-principal statement).

## Usage

```hcl
module "kms" {
  source = "./modules/kms"

  project_name            = "my-project"
  environment             = "prod"
  deletion_window_in_days = 30
  key_domains             = ["s3", "ebs", "cloudwatch_logs", "cloudtrail"]
}
```

## Inputs

| Name                      | Type           | Default                                          | Required | Description                                                                 |
|---------------------------|----------------|--------------------------------------------------|----------|-----------------------------------------------------------------------------|
| `project_name`            | `string`       | —                                                | yes      | Project name used in resource names and tags.                               |
| `environment`             | `string`       | —                                                | yes      | Deployment environment (e.g. `dev`, `staging`, `prod`).                     |
| `deletion_window_in_days` | `number`       | `30`                                             | no       | Days to wait before permanently deleting a scheduled-for-deletion key (7–30).|
| `key_domains`             | `list(string)` | `["s3","ebs","cloudwatch_logs","cloudtrail"]`    | no       | List of data-domain names for which KMS keys will be created.               |

## Outputs

| Name           | Type          | Description                                          |
|----------------|---------------|------------------------------------------------------|
| `key_arns`     | `map(string)` | Map of domain name → KMS key ARN.                    |
| `key_ids`      | `map(string)` | Map of domain name → KMS key ID.                     |
| `key_aliases`  | `map(string)` | Map of domain name → KMS alias name (`alias/...`).   |

## Requirements

| Name      | Version       |
|-----------|---------------|
| Terraform | `>= 1.6.0`   |
| AWS       | `>= 5.40.0`  |
