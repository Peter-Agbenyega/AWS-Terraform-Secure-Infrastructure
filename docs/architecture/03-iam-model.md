# IAM Model

This document describes the Identity and Access Management model for the infrastructure, including how human operators, CI/CD pipelines, and AWS services authenticate and what permissions they hold.

```mermaid
graph TD
    subgraph "Principals"
        HUMAN["Human Admins\n(AWS SSO / IAM Identity Center)"]
        GHA["GitHub Actions\n(OIDC Federation)"]
        EC2IP["EC2 Instance Profile\n(Attached at launch)"]
        SLR["Service-Linked Roles\n(GuardDuty, Config, ELB...)"]
    end

    subgraph "IAM Roles"
        ROLE_ADMIN["Role: InfraAdmin\n(Break-glass, MFA required)"]
        ROLE_READONLY["Role: InfraReadOnly\n(Day-to-day ops)"]
        ROLE_DEPLOY["Role: CICDDeploy\n(Terraform apply)"]
        ROLE_EC2["Role: EC2AppRole\n(Instance profile)"]
        ROLE_SLR["Service-Linked Roles\n(AWS-managed)"]
    end

    subgraph "Policies"
        POL_ADMIN["Policy: AdminAccess\n(Scoped to this account)"]
        POL_READONLY["Policy: ReadOnlyAccess\n(AWS managed)"]
        POL_DEPLOY["Policy: TerraformDeploy\n(Least-privilege CRUD)"]
        POL_EC2["Policy: EC2AppPolicy\n(S3 GetObject, SSM, CW Logs)"]
        POL_KMS["Policy: KMSUsage\n(Encrypt/Decrypt only)"]
        POL_SLR["AWS-Managed Policies\n(per service)"]
    end

    subgraph "Resources"
        RES_S3["S3 Buckets"]
        RES_KMS["KMS CMKs"]
        RES_EC2["EC2 / ASG / ALB"]
        RES_CW["CloudWatch Logs & Metrics"]
        RES_SSM["SSM Parameter Store"]
    end

    HUMAN -->|"Assumes via SSO permission set"| ROLE_ADMIN
    HUMAN -->|"Assumes via SSO permission set"| ROLE_READONLY
    GHA -->|"AssumeRoleWithWebIdentity\n(OIDC token, repo condition)"| ROLE_DEPLOY
    EC2IP -->|"AssumeRole\n(Instance metadata service)"| ROLE_EC2
    SLR -->|"Auto-provisioned"| ROLE_SLR

    ROLE_ADMIN -->|"Attached"| POL_ADMIN
    ROLE_ADMIN -->|"Attached"| POL_KMS
    ROLE_READONLY -->|"Attached"| POL_READONLY
    ROLE_DEPLOY -->|"Attached"| POL_DEPLOY
    ROLE_DEPLOY -->|"Attached"| POL_KMS
    ROLE_EC2 -->|"Attached"| POL_EC2
    ROLE_EC2 -->|"Attached"| POL_KMS
    ROLE_SLR -->|"Attached"| POL_SLR

    POL_ADMIN -->|"Full CRUD (scoped account)"| RES_EC2
    POL_ADMIN -->|"Full CRUD (scoped account)"| RES_S3
    POL_DEPLOY -->|"Plan + Apply lifecycle actions"| RES_EC2
    POL_DEPLOY -->|"PutObject to state bucket only"| RES_S3
    POL_EC2 -->|"GetObject on app prefix only"| RES_S3
    POL_EC2 -->|"PutLogEvents"| RES_CW
    POL_EC2 -->|"GetParameter (app namespace)"| RES_SSM
    POL_KMS -->|"Encrypt / Decrypt / GenerateDataKey"| RES_KMS
    POL_READONLY -->|"Get / List / Describe (no write)"| RES_EC2
    POL_READONLY -->|"Get / List / Describe (no write)"| RES_S3
    POL_SLR -->|"Service-specific read/write"| RES_CW
```

---

## Least-Privilege Approach

### Core Principles

Every principal in this architecture is granted the minimum set of permissions required to perform its documented function. No wildcard `*` actions or `*` resources appear in custom inline or managed policies — all policies use explicit action lists and resource ARN conditions.

### Human Access via AWS IAM Identity Center (SSO)

Human administrators never hold long-lived IAM user credentials. All console and CLI access is brokered through AWS IAM Identity Center, which issues short-lived (1-hour) session credentials when a user authenticates with their corporate IdP (e.g., Okta or Azure AD) and selects a permission set.

- **InfraAdmin** permission set: Used only for break-glass scenarios. Requires MFA step-up. All console sessions are recorded by CloudTrail. Access reviews are run quarterly.
- **InfraReadOnly** permission set: Day-to-day operational access. Cannot mutate resources. Suitable for on-call engineers reviewing logs and metrics.

### GitHub Actions via OIDC

The CI/CD pipeline (GitHub Actions) does not use static IAM access keys. Instead, GitHub's OIDC provider is registered as a trusted identity provider in the AWS account. Workflows assume `Role: CICDDeploy` using `AssumeRoleWithWebIdentity` with a condition that restricts trust to a specific GitHub organization and repository (`token.actions.githubusercontent.com:sub` == `repo:org/repo:ref:refs/heads/main`). This prevents other repositories or branches from assuming the role.

The `TerraformDeploy` policy grants only the lifecycle actions (`ec2:Run*`, `ec2:Terminate*`, `s3:PutObject` on the state bucket, etc.) that Terraform needs for the resources it manages. It does not grant `iam:*` — IAM changes require a separate human approval workflow.

### EC2 Instance Profile

EC2 instances retrieve credentials from the Instance Metadata Service v2 (IMDSv2, hop limit 1) via the attached instance profile. The `EC2AppPolicy` grants:
- `s3:GetObject` scoped to the application data prefix within the designated bucket.
- `ssm:GetParameter` scoped to the `/app/*` namespace in Parameter Store.
- `logs:PutLogEvents` and `logs:CreateLogStream` scoped to the application log group.
- `kms:Decrypt` and `kms:GenerateDataKey` scoped to the application CMK ARN.

No `s3:ListBucket` on all buckets, no `s3:DeleteObject`, and no `iam:*` are included.

### KMS Key Policy Separation of Duties

Each KMS CMK has a key policy that distinguishes between key administrators (can manage rotation, update policy, schedule deletion) and key users (can encrypt/decrypt but cannot alter the key). The EC2 role, deploy role, and GuardDuty service role are key users; only the InfraAdmin role is a key administrator.

### Service-Linked Roles

AWS services (GuardDuty, Config, ELB, Auto Scaling) use AWS-managed service-linked roles. These roles are created automatically when the service is enabled, have policies maintained by AWS, and cannot be edited. They follow the principle of least privilege as defined by the respective service teams.

### Permission Boundary

A permission boundary policy is attached to all non-service-linked IAM roles created by Terraform. The boundary caps the maximum effective permissions to actions within this account's resources, preventing privilege escalation even if a role's attached policies were mistakenly broadened.
