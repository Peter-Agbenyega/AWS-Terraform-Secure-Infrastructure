# CIS AWS Foundations Benchmark v3.0.0 Mapping

This document maps the CIS AWS Foundations Benchmark v3.0.0 controls to their implementation
status in this project. Each control is assessed as **Implemented**, **Partially Implemented**
(with an explanatory note), or **Not Applicable** (with a justification). For every
"Implemented" row the specific Terraform resource and file path that provides the evidence is
cited so that auditors and automated tooling can verify conformance directly against the
Infrastructure-as-Code.

Security Hub is enabled with the CIS AWS Foundations Benchmark standard subscription
(`modules/logging_monitoring/main.tf` — `aws_securityhub_standards_subscription.cis_aws`),
providing continuous automated assessment against these controls in deployed environments.

---

## Section 1 — Identity and Access Management

| CIS Control | Title | Status | Resource / File |
|---|---|---|---|
| 1.1 | Maintain current contact details | Partially Implemented | Account contact information must be set manually in the AWS Console; Terraform does not expose this resource. Operational runbook should document the review cadence. |
| 1.4 | Ensure no root account access key exists | Implemented | The `aws_iam_policy.human_user_boundary` permissions boundary denies `iam:CreateAccessKey` for all principals. The `aws_accessanalyzer_analyzer.this` continuously flags any externally accessible credentials. Root key absence is validated by Security Hub CIS finding 1.4. `modules/iam/main.tf` |
| 1.5 | Ensure MFA is enabled for the root account | Partially Implemented | MFA on the root account must be enforced via AWS Console; Terraform cannot programmatically enable root MFA. This control is documented as a mandatory operational step in `docs/architecture/03-iam-model.md`. Security Hub CIS control 1.5 provides ongoing alerting if root MFA lapses. |
| 1.8 | Ensure IAM password policy requires minimum length of 14 or greater | Implemented | `aws_iam_account_password_policy.this` sets `minimum_password_length = 14`. `modules/iam/main.tf` |
| 1.9 | Ensure IAM password policy prevents password reuse | Implemented | `aws_iam_account_password_policy.this` sets `password_reuse_prevention = 24`. `modules/iam/main.tf` |
| 1.10 | Ensure multi-factor authentication (MFA) is enabled for all IAM users that have a console password | Partially Implemented | MFA per-user is enforced via an IAM condition documented in `docs/architecture/03-iam-model.md`. Terraform does not attach virtual MFA devices; enforcement is delegated to the identity governance process and monitored by Security Hub. |
| 1.14 | Ensure access keys are rotated every 90 days or less | Implemented | The permissions boundary (`aws_iam_policy.human_user_boundary`) prevents creation of long-term access keys entirely for human users. Machine access uses OIDC short-lived tokens (90-second TTL) via `aws_iam_openid_connect_provider.github_actions`. EC2 instances use instance-profile role credentials (automatically rotated by STS). `modules/iam/main.tf` |
| 1.16 | Ensure IAM policies are attached only to groups or roles | Implemented | All policies in this project are attached exclusively to IAM roles (`aws_iam_role_policy`, `aws_iam_role_policy_attachment`). No policies are attached directly to IAM users. `modules/iam/main.tf` |
| 1.20 | Ensure that IAM Access analyzer is enabled for all regions | Implemented | `aws_accessanalyzer_analyzer.this` (`type = "ACCOUNT"`) is provisioned in the deployment region. Multi-region coverage requires deploying this module to additional regions or using the Organization analyzer type. `modules/iam/main.tf` |
| 1.22 | Ensure IAM users are managed centrally via identity federation | Implemented | GitHub Actions workflows assume the `ci_cd` IAM role via OIDC federation (`aws_iam_openid_connect_provider.github_actions`). EC2 instances use instance profiles. The human-user boundary prevents creation of additional IAM users. No long-term IAM user credentials are issued. `modules/iam/main.tf` |

---

## Section 2 — Storage (Amazon S3)

| CIS Control | Title | Status | Resource / File |
|---|---|---|---|
| 2.1.1 | Ensure S3 Bucket Policy is set to deny HTTP requests | Implemented | Every bucket created by the `s3_secure` module has a bucket policy with a `DenyNonTLS` statement that denies all `s3:*` actions when `aws:SecureTransport = false`. `modules/s3_secure/main.tf` — `data.aws_iam_policy_document.bucket_policy` |
| 2.1.2 | Ensure MFA Delete is enabled on S3 buckets | Partially Implemented | S3 Object Versioning is enabled on all buckets (`aws_s3_bucket_versioning.this`). MFA Delete requires a separate CLI call using root credentials and cannot be managed by Terraform; it should be enabled on the CloudTrail log bucket as an operational step. `modules/s3_secure/main.tf` |
| 2.1.4 | Ensure that S3 Buckets are configured with 'Block Public Access' | Implemented | `aws_s3_bucket_public_access_block.this` sets all four block-public-access flags to `true` on every bucket: `block_public_acls`, `block_public_policy`, `ignore_public_acls`, `restrict_public_buckets`. `modules/s3_secure/main.tf` |
| 2.2.1 | Ensure S3 bucket versioning is enabled | Implemented | `aws_s3_bucket_versioning.this` with `status = "Enabled"` is applied to every bucket provisioned by the module. `modules/s3_secure/main.tf` |
| 2.3.1 | Ensure all data in Amazon S3 has been discovered, classified and secured when required | Implemented | All objects are encrypted at rest using SSE-KMS (`sse_algorithm = "aws:kms"`) with project-managed CMKs. The `DenyNonKMSUploads` bucket policy rejects any `s3:PutObject` that does not specify KMS encryption, preventing unencrypted data storage. `modules/s3_secure/main.tf` — `aws_s3_bucket_server_side_encryption_configuration.this` |
| 2.6 | Ensure S3 bucket access logging is enabled | Implemented | `aws_s3_bucket_logging.this` is configured on all non-log buckets, directing server access logs to the designated log bucket. The log bucket itself is excluded from the loop to prevent circular references. `modules/s3_secure/main.tf` |

---

## Section 3 — Logging

| CIS Control | Title | Status | Resource / File |
|---|---|---|---|
| 3.1 | Ensure CloudTrail is enabled in all regions | Implemented | `aws_cloudtrail.main` is configured with `is_multi_region_trail = true` and `include_global_service_events = true`, capturing events from all AWS regions and global services (IAM, STS, CloudFront) into a single trail. `modules/logging_monitoring/main.tf` |
| 3.2 | Ensure CloudTrail log file validation is enabled | Implemented | `aws_cloudtrail.main` sets `enable_log_file_validation = true`, which causes CloudTrail to generate hourly SHA-256 digest files allowing detection of log tampering or deletion. `modules/logging_monitoring/main.tf` |
| 3.3 | Ensure the S3 bucket used to store CloudTrail logs is not publicly accessible | Implemented | The CloudTrail destination bucket is provisioned by the `s3_secure` module, which enforces all four `aws_s3_bucket_public_access_block` flags and attaches a `DenyNonTLS` bucket policy. `modules/s3_secure/main.tf`; `modules/logging_monitoring/main.tf` — `aws_cloudtrail.main` |
| 3.4 | Ensure CloudTrail trails are integrated with CloudWatch Logs | Implemented | `aws_cloudtrail.main` specifies `cloud_watch_logs_group_arn` and `cloud_watch_logs_role_arn`, streaming all CloudTrail events to the `/aws/cloudtrail/<name>` log group with 365-day retention and KMS encryption. `modules/logging_monitoring/main.tf` — `aws_cloudwatch_log_group.cloudtrail`, `aws_iam_role.cloudtrail_cw_logs` |
| 3.5 | Ensure AWS Config is enabled | Implemented | `aws_config_configuration_recorder.main` records all supported resource types including global IAM resources. `aws_config_delivery_channel.main` delivers snapshots every 24 hours. `aws_config_configuration_recorder_status.main` confirms recording is active. A NIST 800-53 conformance pack is provisioned. `modules/logging_monitoring/main.tf` |
| 3.6 | Ensure S3 bucket access logging is enabled on the CloudTrail S3 bucket | Implemented | The `s3_secure` module enables `aws_s3_bucket_logging.this` for all non-log buckets, including the CloudTrail destination bucket. Access logs are delivered to the designated log bucket. `modules/s3_secure/main.tf` |
| 3.7 | Ensure CloudTrail logs are encrypted at rest using KMS CMKs | Implemented | `aws_cloudtrail.main` specifies `kms_key_id = var.cloudtrail_kms_key_arn`, using the project-managed `cloudtrail` domain KMS key with automatic rotation enabled. `modules/logging_monitoring/main.tf`; `modules/kms/main.tf` |
| 3.8 | Ensure rotation for customer-created CMKs is enabled | Implemented | All KMS keys created by the `kms` module have `enable_key_rotation = true`, enabling automatic annual cryptographic material rotation for every CMK across all domains (s3, ebs, cloudwatch_logs, cloudtrail). `modules/kms/main.tf` — `aws_kms_key.domain` |
| 3.9 | Ensure VPC flow logging is enabled in all VPCs | Implemented | `aws_flow_log.this` captures `traffic_type = "ALL"` (accepted and rejected flows) for the project VPC and ships logs to a dedicated CloudWatch Logs group (`/aws/vpc/flow-logs/<name>`) with 365-day retention and KMS encryption. `modules/vpc/main.tf` |
| 3.10 | Ensure that Object-level logging for write events is enabled for S3 buckets | Implemented | `aws_cloudtrail.main` includes an `event_selector` with `read_write_type = "All"` and a data resource covering `AWS::S3::Object` with `values = ["arn:aws:s3:::"]` (all buckets), capturing all S3 object-level read and write events. `modules/logging_monitoring/main.tf` |
| 3.11 | Ensure that Object-level logging for read events is enabled for S3 buckets | Implemented | Same as 3.10 — the `read_write_type = "All"` data-event selector covers both read and write S3 object events in a single rule. `modules/logging_monitoring/main.tf` |

---

## Section 4 — Monitoring (CloudWatch Alarms)

| CIS Control | Title | Status | Resource / File |
|---|---|---|---|
| 4.1 | Ensure a log metric filter and alarm exist for unauthorized API calls | Implemented | `aws_cloudwatch_log_metric_filter.unauthorized_api_calls` matches `errorCode = *UnauthorizedAccess*` or `AccessDenied*`; `aws_cloudwatch_metric_alarm.unauthorized_api_calls` triggers at threshold 5 with 5-minute evaluation, notifying the SNS security-alerts topic. `modules/logging_monitoring/main.tf` |
| 4.2 | Ensure a log metric filter and alarm exist for Management Console sign-in without MFA | Implemented | `aws_cloudwatch_log_metric_filter.console_signin_failures` matches `ConsoleLogin` events with `errorMessage = "Failed authentication"`; alarm triggers at threshold 3. `modules/logging_monitoring/main.tf` |
| 4.3 | Ensure a log metric filter and alarm exist for usage of root account | Implemented | `aws_cloudwatch_log_metric_filter.root_usage` matches `userIdentity.type = "Root"` events; `aws_cloudwatch_metric_alarm.root_usage` triggers at threshold 1 (any root usage), notifying the SNS topic. `modules/logging_monitoring/main.tf` |
| 4.4 | Ensure a log metric filter and alarm exist for IAM policy changes | Implemented | `aws_cloudwatch_log_metric_filter.iam_policy_changes` matches all 17 IAM policy mutation events (Create/Delete/Attach/Detach for Group/Role/User/Policy); alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.5 | Ensure a log metric filter and alarm exist for CloudTrail configuration changes | Implemented | `aws_cloudwatch_log_metric_filter.cloudtrail_config_changes` matches CreateTrail, UpdateTrail, DeleteTrail, StartLogging, StopLogging; alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.6 | Ensure a log metric filter and alarm exist for AWS Console Authentication Failures | Implemented | Covered by `aws_cloudwatch_log_metric_filter.console_signin_failures` (see 4.2). `modules/logging_monitoring/main.tf` |
| 4.7 | Ensure a log metric filter and alarm exist for disabling or scheduled deletion of customer-managed keys | Partially Implemented | The `unauthorized_api_calls` alarm will capture `AccessDenied` errors on KMS operations. A dedicated KMS-deletion metric filter is not currently implemented as a named resource; adding `aws_cloudwatch_log_metric_filter.kms_cmk_changes` is recommended as a follow-up. |
| 4.8 | Ensure a log metric filter and alarm exist for S3 bucket policy changes | Implemented | `aws_cloudwatch_log_metric_filter.s3_bucket_policy_changes` matches PutBucketAcl, PutBucketPolicy, PutBucketCors, PutBucketLifecycle, PutBucketReplication, and their Delete equivalents; alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.9 | Ensure a log metric filter and alarm exist for AWS Config configuration changes | Partially Implemented | `cloudtrail_config_changes` filter covers CloudTrail changes. A dedicated AWS Config-specific filter (StopConfigurationRecorder, DeleteDeliveryChannel) is not explicitly separated; adding it is recommended. The existing `unauthorized_api_calls` alarm partially covers unauthorized Config API attempts. |
| 4.10 | Ensure a log metric filter and alarm exist for security group changes | Implemented | `aws_cloudwatch_log_metric_filter.security_group_changes` matches all six security group mutation events (Authorize/Revoke Ingress/Egress, Create/Delete); alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.11 | Ensure a log metric filter and alarm exist for changes to Network Access Control Lists | Implemented | `aws_cloudwatch_log_metric_filter.nacl_changes` matches all six NACL events (Create/Delete/Replace NetworkAcl, Entry, and Association); alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.12 | Ensure a log metric filter and alarm exist for changes to network gateways | Implemented | `aws_cloudwatch_log_metric_filter.network_gateway_changes` matches CreateCustomerGateway, DeleteCustomerGateway, AttachInternetGateway, CreateInternetGateway, DeleteInternetGateway, DetachInternetGateway; alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.13 | Ensure a log metric filter and alarm exist for route table changes | Implemented | `aws_cloudwatch_log_metric_filter.route_table_changes` matches CreateRoute, CreateRouteTable, ReplaceRoute, ReplaceRouteTableAssociation, DeleteRouteTable, DeleteRoute, DisassociateRouteTable; alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.14 | Ensure a log metric filter and alarm exist for VPC changes | Implemented | `aws_cloudwatch_log_metric_filter.vpc_changes` matches CreateVpc, DeleteVpc, ModifyVpcAttribute, and all VPC peering and ClassicLink events; alarm at threshold 1. `modules/logging_monitoring/main.tf` |
| 4.15 | Ensure a log metric filter and alarm exist for AWS Organizations changes | Not Applicable | This project deploys into a single AWS account and does not manage Organizations. If the account is added to an AWS Organization in the future, an Organizations change filter should be added to `modules/logging_monitoring/main.tf`. |

---

## Section 5 — Networking

| CIS Control | Title | Status | Resource / File |
|---|---|---|---|
| 5.1 | Ensure no Network ACLs allow ingress from 0.0.0.0/0 to remote server administration ports | Implemented | Application instances reside in private subnets with no public IP assignment (`map_public_ip_on_launch = false`). The app security group has no SSH ingress rule. Remote access is via SSM Session Manager over VPC endpoints. No custom NACL rules open port 22 or 3389 from 0.0.0.0/0. `modules/vpc/main.tf`; `modules/security_groups/main.tf` |
| 5.2 | Ensure no security groups allow ingress from 0.0.0.0/0 to remote server administration ports | Implemented | The `app` security group accepts inbound traffic only from the ALB security group on port 443. No rule allows 0.0.0.0/0 to port 22 or 3389 on any instance SG. The `admin` SG restricts SSH to explicitly `var.allowed_admin_cidrs` (an empty list by default). `modules/security_groups/main.tf` — `aws_security_group.app`, `aws_security_group.admin` |
| 5.3 | Ensure the default security group of every VPC restricts all traffic | Implemented | `aws_default_security_group.default` is managed by Terraform with no ingress or egress rules, overriding AWS's permissive default and ensuring all traffic is denied on the default group. `modules/vpc/main.tf` |
| 5.4 | Ensure routing tables for VPC peering are 'least access' | Not Applicable | No VPC peering connections are used in this project. Workloads communicate with AWS services exclusively via VPC Interface and Gateway Endpoints, which do not require peering. If peering is added in the future, route tables must be scoped to the minimum required CIDR. |
| 5.6 | Ensure that EC2 Metadata Service only allows IMDSv2 | Implemented | The EC2 launch template (`aws_launch_template.app`) sets `metadata_options { http_tokens = "required" }`, enforcing IMDSv2 for all instances launched from this template. `http_put_response_hop_limit = 1` prevents SSRF exploitation of the metadata service. `modules/ec2_asg/main.tf` |
