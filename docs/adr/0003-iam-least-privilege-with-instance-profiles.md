# ADR 0003: IAM Least Privilege with Instance Profiles

## Status

Accepted

## Context

EC2 instances and CI/CD pipelines require programmatic access to AWS APIs (S3, SSM Parameter Store, KMS, CloudWatch Logs, etc.). Three credential delivery mechanisms were evaluated:

- **Long-lived IAM access keys**: Simple to implement, but keys can be exfiltrated, forgotten in code, or missed during rotation cycles. Violates NIST IA-5 guidance on authenticator management and creates significant credential hygiene burden.
- **IAM Instance Profiles (EC2 metadata service)**: Temporary credentials delivered via the EC2 Instance Metadata Service (IMDS). No secrets to store, no rotation burden. Credentials are automatically rotated by the AWS STS service every few hours.
- **IAM Identity Center / SSO with assumed roles**: Ideal for human operators but not directly applicable to machine workloads running on EC2 without additional tooling.
- **OIDC Federation for CI/CD**: GitHub Actions supports OpenID Connect, allowing workflows to exchange a short-lived GitHub-issued JWT for AWS STS credentials without storing any AWS secrets in GitHub.

The principle of least privilege (NIST AC-6) requires that each workload receives only the permissions necessary for its specific function, and no more.

## Decision

All EC2 instances will authenticate to AWS APIs exclusively via **IAM Instance Profiles**, implemented in `modules/iam/main.tf` using `aws_iam_role`, `aws_iam_instance_profile`, and scoped `aws_iam_role_policy` (inline) or `aws_iam_role_policy_attachment` resources. Key rules:

1. No `aws_iam_access_key` resources are created anywhere in this codebase. Any detected access key in code or state is treated as a security incident.
2. Each functional role (application server, bastion, ECS task) has its own IAM role with a distinct trust policy and the minimum required permissions expressed as inline policies scoped to specific resource ARNs where possible.
3. GitHub Actions workflows authenticate via an **OIDC identity provider** (`aws_iam_openid_connect_provider`) with a role whose trust policy restricts assumption to specific repository branches and workflow conditions.
4. All IAM roles include a permissions boundary where the blast radius of a compromised instance must be limited.

## Consequences

**Positive:**
- No long-lived credentials to rotate, audit, or accidentally commit.
- Temporary STS credentials from instance profiles are automatically scoped and expire, limiting the window of exposure if intercepted.
- OIDC federation for GitHub Actions eliminates the need to store `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` in GitHub Secrets entirely.
- Inline policies co-located with role definitions in `modules/iam/main.tf` make it straightforward to audit what each role can do.

**Negative / Trade-offs:**
- Crafting minimal IAM policies requires careful analysis of API call patterns for each workload; over-permissive wildcards are easy defaults that must be actively resisted.
- Policy updates require a Terraform apply, adding a small operational overhead compared to directly editing a managed policy in the console.
- OIDC trust policy conditions (e.g., restricting to `repo:org/repo:ref:refs/heads/main`) must be kept in sync with actual branch strategies or CI will break.
