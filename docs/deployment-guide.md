# Deployment Guide

**Project:** AWS Terraform Secure Infrastructure
**Last Updated:** 2025-05-03

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [AWS Account Setup](#aws-account-setup)
3. [OIDC Configuration for GitHub Actions](#oidc-configuration-for-github-actions)
4. [Configure Terraform Variables](#configure-terraform-variables)
5. [Configure the Remote Backend](#configure-the-remote-backend)
6. [Deploy the Infrastructure](#deploy-the-infrastructure)
7. [Post-Deployment Verification Checklist](#post-deployment-verification-checklist)
8. [Destroying the Infrastructure](#destroying-the-infrastructure)
9. [Troubleshooting](#troubleshooting)

---

## Prerequisites

Ensure the following tools and permissions are in place before starting.

### Required Tools

| Tool | Minimum Version | Install |
|------|----------------|---------|
| Terraform | >= 1.6.0 | https://developer.hashicorp.com/terraform/install |
| AWS CLI | >= 2.13.0 | https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html |
| Git | >= 2.40.0 | https://git-scm.com/downloads |

Verify installed versions:

```bash
terraform version
aws --version
git --version
```

### AWS Permissions

The IAM identity (user or role) used to run Terraform must have administrator-level access to the target AWS account. For production environments, use a dedicated deployment role rather than a personal IAM user.

At minimum, the following services must be accessible:

- EC2, VPC, Auto Scaling
- S3, DynamoDB (for remote state)
- IAM (roles, policies, instance profiles)
- KMS
- CloudTrail, CloudWatch, Config, GuardDuty, Security Hub
- SNS

### Configure AWS CLI Credentials

```bash
aws configure
# Enter your Access Key ID, Secret Access Key, region (us-east-1), and output format (json)
```

Or, if using AWS SSO:

```bash
aws configure sso
aws sso login --profile <your-profile>
export AWS_PROFILE=<your-profile>
```

Verify authentication:

```bash
aws sts get-caller-identity
```

---

## AWS Account Setup

Before initializing Terraform, create the S3 bucket and DynamoDB table that will hold the Terraform remote state. These resources must be created manually (they cannot be managed by the same Terraform configuration that uses them).

### 1. Create the S3 State Bucket

Replace `<your-state-bucket-name>` with a globally unique name (e.g., `acme-secure-infra-tfstate`).

```bash
# Create the bucket
aws s3api create-bucket \
  --bucket <your-state-bucket-name> \
  --region us-east-1

# Enable versioning (required for state recovery)
aws s3api put-bucket-versioning \
  --bucket <your-state-bucket-name> \
  --versioning-configuration Status=Enabled

# Enable server-side encryption
aws s3api put-bucket-encryption \
  --bucket <your-state-bucket-name> \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "aws:kms"
      },
      "BucketKeyEnabled": true
    }]
  }'

# Block all public access
aws s3api put-public-access-block \
  --bucket <your-state-bucket-name> \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
```

### 2. Create the DynamoDB State Lock Table

```bash
aws dynamodb create-table \
  --table-name <your-lock-table-name> \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

A common naming convention is `<project>-tfstate-lock` (e.g., `acme-secure-infra-tfstate-lock`).

---

## OIDC Configuration for GitHub Actions

If you plan to run Terraform from GitHub Actions, configure an OIDC trust relationship so that GitHub Actions can assume an IAM role without storing long-lived credentials as repository secrets.

### 1. Create the OIDC Identity Provider

```bash
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1
```

### 2. Create an IAM Role for GitHub Actions

Create a trust policy file `github-actions-trust.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:<YOUR_GITHUB_ORG>/<YOUR_REPO>:*"
        }
      }
    }
  ]
}
```

Create the role:

```bash
aws iam create-role \
  --role-name GitHubActionsDeployRole \
  --assume-role-policy-document file://github-actions-trust.json

aws iam attach-role-policy \
  --role-name GitHubActionsDeployRole \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

> For production, replace `AdministratorAccess` with a custom least-privilege policy scoped to the resources this project manages.

### 3. Update Your GitHub Actions Workflow

In your workflow YAML, add:

```yaml
permissions:
  id-token: write
  contents: read

- name: Configure AWS credentials
  uses: aws-actions/configure-aws-credentials@v4
  with:
    role-to-assume: arn:aws:iam::<ACCOUNT_ID>:role/GitHubActionsDeployRole
    aws-region: us-east-1
```

---

## Configure Terraform Variables

### 1. Copy the Example Variables File

```bash
cp terraform.tfvars.example terraform.tfvars
```

### 2. Customize terraform.tfvars

Open `terraform.tfvars` in your editor and set values appropriate for your environment:

```hcl
# Project identity
project_name = "secure-infra"
environment  = "prod"   # dev | staging | prod
aws_region   = "us-east-1"
cost_center  = "engineering"

# Network
vpc_cidr             = "10.0.0.0/16"
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
availability_zones   = ["us-east-1a", "us-east-1b", "us-east-1c"]

# Compute
instance_type    = "t3.small"
min_size         = 2
max_size         = 6
desired_capacity = 2

# Security — restrict to your corporate egress CIDR(s)
allowed_admin_cidrs = ["10.1.0.0/16"]

# Security services
enable_guardduty    = true
enable_config       = true
enable_cloudtrail   = true
enable_security_hub = true

# KMS
kms_deletion_window_days = 30

# Cost optimization (set to true for dev/staging only)
single_nat_gateway = false

# Alerting
alert_email = "security-alerts@example.com"
```

**Important:** Do not commit `terraform.tfvars` to source control if it contains sensitive values. It is listed in `.gitignore` by convention.

---

## Configure the Remote Backend

### 1. Copy the Example Backend File

```bash
cp backend.tf.example backend.tf
```

### 2. Customize backend.tf

```hcl
terraform {
  backend "s3" {
    bucket         = "<your-state-bucket-name>"
    key            = "secure-infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "<your-lock-table-name>"
    encrypt        = true
  }
}
```

Replace the placeholder values with the bucket and table names you created in the [AWS Account Setup](#aws-account-setup) section.

**Note:** `backend.tf` should not be committed if it contains environment-specific values, or it should be committed with clearly documented environment-specific branches.

---

## Deploy the Infrastructure

### Step 1: Initialize Terraform

Downloads required providers and configures the remote backend:

```bash
terraform init
```

Expected output includes:
```
Terraform has been successfully initialized!
```

If you change providers or the backend configuration, re-run `terraform init -reconfigure`.

### Step 2: Validate Configuration

```bash
terraform validate
```

All modules must report `Success! The configuration is valid.`

### Step 3: Review the Plan

```bash
terraform plan -out=tfplan
```

Carefully review every resource in the plan output:

- Confirm the number of resources to be created matches expectations.
- Check that no existing resources will be unexpectedly destroyed (look for `-/+` or `-` symbols).
- Pay particular attention to KMS key changes, IAM policy modifications, and security group rules.

### Step 4: Apply

```bash
terraform apply tfplan
```

Type `yes` at the confirmation prompt. A full first-time deployment typically takes 10–20 minutes.

On success, Terraform outputs key values including VPC ID, subnet IDs, and the ALB DNS name.

---

## Post-Deployment Verification Checklist

After a successful `terraform apply`, verify that all security controls are active and functioning.

### CloudTrail

```bash
# Confirm the trail is logging
aws cloudtrail get-trail-status --name <trail-name> --region us-east-1
# Expect: "IsLogging": true
```

Navigate to the CloudTrail S3 bucket and confirm log files are being written (allow 5–10 minutes after deployment).

### GuardDuty

```bash
# Confirm GuardDuty is enabled and active
aws guardduty list-detectors --region us-east-1
# Expect: a non-empty list of detector IDs

DETECTOR_ID=$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)
aws guardduty get-detector --detector-id $DETECTOR_ID
# Expect: "Status": "ENABLED"
```

### AWS Config

```bash
# Confirm Config is recording
aws configservice describe-configuration-recorder-status --region us-east-1
# Expect: "recording": true for each recorder
```

Verify Config rules are deployed and evaluating:

```bash
aws configservice describe-config-rules --region us-east-1
```

### Security Hub

```bash
# Confirm Security Hub is enabled
aws securityhub describe-hub --region us-east-1
# Expect a valid HubArn

# Check enabled standards
aws securityhub get-enabled-standards --region us-east-1
```

Expect at minimum: AWS Foundational Security Best Practices and CIS AWS Foundations Benchmark.

### VPC Flow Logs

```bash
# Confirm flow logs are active on the VPC
VPC_ID=$(terraform output -raw vpc_id)
aws ec2 describe-flow-logs \
  --filter "Name=resource-id,Values=$VPC_ID" \
  --region us-east-1
# Expect: at least one flow log with "FlowLogStatus": "ACTIVE"
```

### ALB Health

```bash
# Get ALB DNS name from Terraform outputs
terraform output alb_dns_name

# Confirm target group health
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn> \
  --region us-east-1
```

### KMS Keys

```bash
# List all keys and confirm they are enabled
aws kms list-keys --region us-east-1
```

### SNS Alert Subscription

If `alert_email` was set, check that the subscription confirmation email was received and confirm it. Unconfirmed subscriptions will not receive alerts.

---

## Destroying the Infrastructure

> **Warning:** This permanently deletes all resources. Ensure all data has been backed up and the action has been approved.

```bash
terraform destroy
```

Resources with `prevent_destroy = true` lifecycle rules (such as KMS keys and S3 buckets with versioning) must be manually removed from the state or have their protection lifted before `destroy` will succeed.

---

## Troubleshooting

| Problem | Likely Cause | Resolution |
|---------|-------------|------------|
| `Error acquiring state lock` | A previous apply was interrupted | Delete the DynamoDB lock item manually (see runbook) |
| `Error: AccessDenied` on `terraform init` | Insufficient IAM permissions | Verify the deploying identity has S3 and DynamoDB access |
| `Error: InvalidClientTokenId` | Invalid or expired AWS credentials | Re-run `aws configure` or refresh SSO token |
| GuardDuty detector already exists | Account previously had GuardDuty enabled | Import the existing detector: `terraform import module.logging_monitoring.aws_guardduty_detector.main <detector-id>` |
| Security Hub already enabled | Account previously had Security Hub enabled | Import or use `terraform import` for the hub resource |
| `terraform validate` fails | Syntax error or missing required variable | Check the specific error message; ensure `terraform.tfvars` is complete |
