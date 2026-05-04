# AWS Well-Architected Framework — Security Pillar

This document walks through the seven design principles and ten security questions (SEC 1 through
SEC 10) of the AWS Well-Architected Framework Security Pillar, explaining how this project
addresses each principle and question with specific reference to the Terraform modules and
resources implemented in this repository.

---

## Design Principles

### 1. Implement a Strong Identity Foundation

Every component in this project obtains AWS credentials through short-lived, role-based mechanisms
rather than long-term static keys. EC2 instances assume the `ec2_instance_profile` IAM role
(`modules/iam/main.tf` — `aws_iam_role.ec2_instance_profile`) to obtain temporary STS credentials
automatically rotated by the AWS platform. GitHub Actions CI/CD workflows exchange GitHub-issued
OIDC JWT tokens for temporary credentials via `aws_iam_openid_connect_provider.github_actions`,
eliminating any long-term access keys from repository secrets. A permissions boundary
(`aws_iam_policy.human_user_boundary`) is applied to all human IAM user entities and explicitly
denies `iam:CreateAccessKey` and `iam:CreateUser`, ensuring that the proliferation of long-term
credentials is structurally blocked at the IAM layer. The account password policy enforces 14-character
minimums, complexity requirements, 90-day rotation, and 24-password reuse prevention.

### 2. Enable Traceability

Every AWS API call is captured by the multi-region CloudTrail trail (`aws_cloudtrail.main`,
`modules/logging_monitoring/main.tf`) with `include_global_service_events = true` so that IAM,
STS, and CloudFront activity is recorded alongside regional events. CloudTrail logs are streamed to
a CloudWatch Logs group with 365-day retention and KMS encryption. VPC Flow Logs
(`aws_flow_log.this`, `modules/vpc/main.tf`) capture all accepted and rejected network flows for
the project VPC. S3 server access logging (`aws_s3_bucket_logging.this`, `modules/s3_secure/main.tf`)
records all object-level requests on every application bucket. Eleven CloudWatch metric filters and
alarms provide near-real-time notifications for high-priority events. AWS Config records all resource
configuration changes, and Security Hub aggregates findings from GuardDuty, IAM Access Analyzer,
and Config into a single audit pane.

### 3. Apply Security at All Layers

Security controls are applied at every tier of the stack rather than relying on a single perimeter.
At the edge, AWS WAFv2 (`aws_wafv2_web_acl.app`, `modules/ec2_asg/main.tf`) evaluates every HTTP
request against three AWS Managed Rule Groups (Common, KnownBadInputs, AmazonIpReputationList) and
a rate-based rule before forwarding to the ALB. At the network layer, the VPC separates public
(ALB) and private (compute) tiers, with NAT gateways providing egress-only internet access for
private instances and VPC endpoints routing AWS API traffic inside the VPC. Security groups implement
principle-of-least-privilege rules at the virtual-machine layer. At the data layer, all objects are
encrypted with SSE-KMS, and bucket policies enforce TLS in transit and KMS on upload. At the
compute layer, IMDSv2 is required, EBS volumes are encrypted, and instances have no public IPs or
inbound SSH rules.

### 4. Automate Security Best Practices

Security configuration is encoded as Terraform HCL, eliminating manual console changes that cannot
be audited or reproduced. The CI/CD pipeline (`.github/workflows/security-scan.yml`) runs four
automated security scanners — Checkov, tfsec, Trivy, and Gitleaks — on every pull request and push
to `main`, with `soft_fail: false` for Checkov and `exit-code: 1` for Trivy ensuring that HIGH and
CRITICAL findings block merges. Pre-commit hooks (`.pre-commit-config.yaml`) enforce the same
scanners locally before a commit can be created, catching issues before they reach the remote
repository. `terraform fmt` and `terraform validate` checks ensure consistent, syntactically valid
configuration. GuardDuty continuously monitors runtime behavior without requiring manual rule
authoring.

### 5. Protect Data in Transit and at Rest

All data in transit is protected by TLS. The ALB HTTPS listener uses `ELBSecurityPolicy-TLS13-1-2-2021-06`
(supporting TLS 1.3, requiring at least TLS 1.2), and HTTP on port 80 is permanently redirected to
HTTPS with an HTTP 301 response (`modules/ec2_asg/main.tf`). The ALB target group communicates
with instances on port 443/HTTPS. S3 bucket policies include a `DenyNonTLS` statement that blocks
all API calls made without `aws:SecureTransport = true`. VPC endpoints for SSM, S3, and
EC2Messages route traffic over the AWS backbone without traversing the public internet. All data at
rest is encrypted using project-managed KMS CMKs: S3 objects (SSE-KMS with bucket key), EBS
volumes (CMK via launch template), CloudWatch Logs groups (CMK), SNS topics (CMK), and CloudTrail
logs (CMK). All CMKs have automatic annual rotation enabled (`enable_key_rotation = true`).

### 6. Keep People Away from Data

EC2 instances have no inbound SSH rule on the application security group, and no bastion host is
deployed. Operator access is provided exclusively through AWS Systems Manager Session Manager,
which requires no open network ports and generates a full audit trail in CloudTrail. The IAM
instance profile grants only the specific S3 bucket and KMS key ARNs the application needs —
no console access, no arbitrary S3 listing. The permissions boundary applied to human users
prevents them from creating access keys or new IAM users. All automated access uses OIDC
federation with short-lived tokens scoped to a specific GitHub organization and repository.
The `DenyNonKMSUploads` bucket policy prevents unencrypted object writes even if IAM permissions
would otherwise allow them.

### 7. Prepare for Security Events

The project implements multiple layers of detection and response preparation. GuardDuty
(`aws_guardduty_detector.main`) performs continuous ML-based threat detection and publishes findings
to Security Hub. Eleven CloudWatch metric filters and alarms with 5-minute evaluation periods provide
near-real-time alerting for high-priority events, all routing notifications to the encrypted SNS
security-alerts topic (`aws_sns_topic.security_alerts`). CloudTrail log-file integrity validation
(`enable_log_file_validation = true`) provides tamper evidence for the audit trail. The threat model
(`docs/architecture/06-threat-model-stride.md`) documents STRIDE-based threat analysis. The security
policy (`SECURITY.md`) defines the vulnerability disclosure process. AWS Config with the NIST 800-53
conformance pack provides configuration drift detection that can trigger automated remediation rules.

---

## Security Questions (SEC 1 through SEC 10)

### SEC 1 — How do you securely operate your workload?

**Question:** How do you maintain the security properties of the workload, including those of the
infrastructure?

This workload is operated entirely through Infrastructure as Code (Terraform). No manual console
changes are expected or supported in the CI/CD flow. Every change to infrastructure configuration
goes through a GitHub pull request that must pass `terraform fmt`, `terraform validate`, TFLint,
Checkov, tfsec, Trivy, and Gitleaks checks before merge (`.github/workflows/terraform-ci.yml`,
`.github/workflows/security-scan.yml`). AWS Config records all resource configuration states and
detects drift. Security Hub aggregates compliance findings against NIST 800-53 Rev. 5 and CIS AWS
Foundations Benchmark standards. The NIST 800-53 conformance pack
(`aws_config_conformance_pack.nist_800_53`, `modules/logging_monitoring/main.tf`) provides
managed-rule-based assessment. ADRs in `docs/adr/` document the reasoning behind security-critical
architectural decisions such as the choice of Terraform for IaC and the multi-AZ subnet design.

### SEC 2 — How do you manage identities for people and machines?

**Question:** How do you manage credentials and authentication for your workload?

Machine identities are managed exclusively through IAM roles with STS-issued temporary credentials.
The EC2 instance profile role (`aws_iam_role.ec2_instance_profile`) enables applications to call
AWS APIs without storing any credentials on disk. The GitHub Actions OIDC provider
(`aws_iam_openid_connect_provider.github_actions`) federates CI/CD workflows with AWS, scoped to a
specific `github_org/github_repo` subject claim to prevent cross-repository token substitution
attacks (`modules/iam/main.tf`). Human identities are constrained by a permissions boundary
(`aws_iam_policy.human_user_boundary`) that structurally blocks long-term access key creation.
IAM Access Analyzer (`aws_accessanalyzer_analyzer.this`) continuously evaluates all resource-based
policies for unintended external access grants. The account password policy enforces credential
strength standards.

### SEC 3 — How do you manage permissions for people and machines?

**Question:** How do you grant least privilege and enforce separation of duties?

Every IAM policy in this project is scoped to the minimum set of actions on the minimum set of
resources. The EC2 instance profile inline policy (`data.aws_iam_policy_document.ec2_custom`)
allows only `s3:GetObject`/`s3:PutObject` on specific bucket ARNs and `kms:Decrypt`/
`kms:GenerateDataKey` on specific key ARNs, with `cloudwatch:PutMetricData` as the sole wildcard
action (an AWS-imposed limitation). The CI/CD role policy
(`data.aws_iam_policy_document.ci_cd_terraform`) allows only Terraform state operations on the
state bucket and DynamoDB lock table. KMS key policies use `kms:ViaService` conditions to restrict
key usage to specific AWS services and source accounts, preventing cross-account key abuse. IAM
Access Analyzer provides continuous audit of resource policies. All policies use explicit resource
ARNs wherever AWS allows resource-level restrictions.

### SEC 4 — How do you detect and investigate security events?

**Question:** How do you capture and analyze events to understand threats?

Detection is implemented through four complementary mechanisms. First, CloudTrail captures all API
activity (management and S3 data events) across all regions and streams to CloudWatch Logs with
365-day retention. Second, eleven CloudWatch metric filters continuously monitor the CloudTrail log
stream for the highest-priority event categories (root usage, authentication failures, IAM changes,
network changes, unauthorized API calls) and trigger SNS alarms within 5 minutes
(`modules/logging_monitoring/main.tf`). Third, GuardDuty analyzes CloudTrail, VPC Flow Logs, DNS
logs, and S3 data events using ML-based anomaly detection. Fourth, Security Hub aggregates findings
from GuardDuty, IAM Access Analyzer, and AWS Config under a normalized finding format, enabling
correlation across detection sources. VPC Flow Logs provide independent network-layer visibility.
The threat model in `docs/architecture/06-threat-model-stride.md` provides the STRIDE-based
framework for interpreting security events.

### SEC 5 — How do you protect your network resources?

**Question:** How do you protect your network from unauthorized access?

Network protection is implemented in four layers. At the edge, WAFv2 (`aws_wafv2_web_acl.app`)
applies AWS Managed Rule Groups (Common, KnownBadInputs, IP Reputation) and rate limiting (2,000
requests per IP per 5 minutes) before traffic reaches the ALB. At the VPC boundary, the default
security group is locked to zero rules (`aws_default_security_group.default`), and a two-tier
subnet architecture places the ALB in public subnets and application instances in private subnets
with no public IP assignment. Between tiers, the ALB security group forwards only to the app
security group on port 443, and the app security group accepts only traffic from the ALB security
group. AWS API calls from private instances traverse VPC endpoints (S3 Gateway, SSM/EC2Messages/
SSMMessages Interface) rather than the public internet, reducing the attack surface. VPC Flow Logs
capture all network traffic for post-incident analysis.

### SEC 6 — How do you protect your compute resources?

**Question:** How do you protect EC2 instances, containers, and functions from vulnerabilities?

EC2 instances are hardened through the launch template (`aws_launch_template.app`): Amazon Linux
2023 provides the latest OS-level security patches, IMDSv2 is required (`http_tokens = "required"`,
`http_put_response_hop_limit = 1`), EBS root volumes are encrypted with a project-managed CMK,
and detailed monitoring is enabled. Instances are placed in private subnets with no public IPs and
no inbound SSH rules. The Auto Scaling Group uses rolling instance refresh to replace instances
whenever the launch template is updated, ensuring configuration drift is automatically corrected.
Checkov, tfsec, and Trivy IaC scanners verify the launch template configuration on every pull
request. GuardDuty monitors runtime behavior for known threat indicators. The user data script
(`modules/ec2_asg/user_data.sh`) bootstraps the instance configuration at launch.

### SEC 7 — How do you classify your data?

**Question:** How do you classify data to protect and retain it appropriately?

Data classification in this project is implemented structurally: all data stored in S3 is treated
as sensitive by default. The `s3_secure` module enforces SSE-KMS encryption on every object write,
rejects unencrypted uploads via the `DenyNonKMSUploads` bucket policy, blocks all public access,
and enables versioning for data recovery. Buckets are named by `purpose` (e.g., `logs`, `app-data`,
`cloudtrail`) making data domain classification explicit in the resource name. Lifecycle policies
transition data to cost-efficient storage tiers (STANDARD_IA at 30 days, GLACIER at 90 days) while
preserving a 365-day version history. IAM Access Analyzer provides automated discovery of any
unintended external data access grants (`modules/iam/main.tf`).

### SEC 8 — How do you protect your data at rest?

**Question:** How do you protect data at rest from unauthorized access?

All data at rest is encrypted using AWS KMS customer-managed keys. S3 objects use SSE-KMS with
`bucket_key_enabled = true` for cost efficiency (`modules/s3_secure/main.tf`). EBS root volumes on
EC2 instances use `encrypted = true` with the project's EBS-domain CMK (`modules/ec2_asg/main.tf`).
CloudWatch Logs groups are encrypted with a `cloudwatch_logs`-domain CMK. The CloudTrail-dedicated
SNS topic and CloudWatch log group use CMKs. The KMS module creates one CMK per domain (s3, ebs,
cloudwatch_logs, cloudtrail), each with automatic annual rotation, a scoped key policy using
`kms:ViaService` conditions, and a 30-day deletion window (`modules/kms/main.tf`). The
`DenyNonKMSUploads` S3 bucket policy provides a policy-level backstop against unencrypted writes
even if IAM permissions would otherwise permit them.

### SEC 9 — How do you protect your data in transit?

**Question:** How do you protect data in transit from unauthorized access?

All data in transit is encrypted with TLS. The ALB HTTPS listener enforces
`ELBSecurityPolicy-TLS13-1-2-2021-06`, which supports TLS 1.3 and requires a minimum of TLS 1.2,
eliminating older vulnerable protocol versions. HTTP requests on port 80 receive an HTTP 301
permanent redirect to HTTPS before any application processing occurs. The ALB forwards requests to
instances on port 443 with HTTPS health checks. The `DenyNonTLS` bucket policy on all S3 buckets
blocks any API call that arrives over an unencrypted HTTP connection
(`aws:SecureTransport = false`). AWS API calls from private instances travel over VPC Interface
Endpoints, which use TLS and keep traffic on the AWS backbone. The ALB is configured with
`drop_invalid_header_fields = true` to reject malformed HTTP headers that could be used for
request-smuggling attacks.

### SEC 10 — How do you anticipate, respond to, and recover from incidents?

**Question:** How do you prepare to respond to and recover from security incidents?

Incident preparedness is addressed across multiple dimensions. Detection capabilities (GuardDuty,
Security Hub, CloudWatch alarms) provide rapid notification of security events via the SNS
security-alerts topic. CloudTrail log-file integrity validation (`enable_log_file_validation = true`)
ensures the audit trail is trustworthy during incident investigation. VPC Flow Logs and S3 access
logs provide independent forensic evidence. S3 versioning (`aws_s3_bucket_versioning.this`) enables
point-in-time data recovery. CloudTrail log retention of 365 days supports post-incident timeline
reconstruction. The `SECURITY.md` file documents the vulnerability disclosure and incident response
process. AWS Config records configuration history, enabling before-and-after comparison of resource
states during incident investigation. The Terraform IaC baseline allows rapid environment
reconstruction if infrastructure must be rebuilt from a known-good state.
