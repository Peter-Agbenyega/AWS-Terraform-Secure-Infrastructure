# Logging and Monitoring

This document describes the logging architecture, log aggregation paths, alerting pipeline, and the mapping of CloudWatch alarms to NIST 800-53 security controls.

```mermaid
graph LR
    subgraph "Log Sources"
        VPCFL["VPC Flow Logs"]
        CT["CloudTrail\n(Management + Data Events)"]
        ALBACC["ALB Access Logs"]
        S3ACC["S3 Server Access Logs"]
        CFGREC["AWS Config\n(Configuration Recorder)"]
        GD["Amazon GuardDuty\n(Findings)"]
    end

    subgraph "Log Destinations"
        CWL["CloudWatch Logs\nLog Groups"]
        S3LOGS["S3 Log Archive Bucket\n(Versioned, Encrypted)"]
    end

    subgraph "Alerting Pipeline"
        CWMF["CloudWatch\nMetric Filters"]
        CWALARM["CloudWatch Alarms"]
        SNS["SNS Topic\n(PagerDuty / Email)"]
    end

    subgraph "Security Aggregation"
        SECHUB["AWS Security Hub\n(NIST 800-53 Standard)"]
    end

    VPCFL -->|"Publish to log group"| CWL
    CT -->|"CloudWatch Logs integration"| CWL
    CT -->|"S3 delivery (primary)"| S3LOGS
    ALBACC -->|"S3 delivery"| S3LOGS
    S3ACC -->|"S3 delivery"| S3LOGS
    CFGREC -->|"S3 delivery + SNS"| S3LOGS
    GD -->|"EventBridge → CloudWatch"| CWL

    CWL --> CWMF
    CWMF --> CWALARM
    CWALARM --> SNS

    CT -->|"Findings integration"| SECHUB
    CFGREC -->|"Compliance findings"| SECHUB
    GD -->|"Threat findings"| SECHUB
```

---

## Log Retention and Lifecycle

| Log Type | Primary Destination | Retention | Transition to Glacier | WORM / Integrity |
|---|---|---|---|---|
| CloudTrail (mgmt events) | S3 + CloudWatch Logs | 7 years | After 90 days | Log file validation + S3 Object Lock |
| CloudTrail (data events) | S3 + CloudWatch Logs | 2 years | After 90 days | Log file validation |
| VPC Flow Logs | CloudWatch Logs | 1 year | N/A (CW) | CloudWatch retention lock |
| ALB Access Logs | S3 | 1 year | After 30 days | S3 versioning |
| S3 Server Access Logs | S3 | 1 year | After 30 days | S3 versioning |
| AWS Config Snapshots | S3 | 7 years | After 90 days | S3 Object Lock |
| GuardDuty Findings | CloudWatch Logs + Security Hub | 90 days (CW) | N/A | Security Hub archive |

---

## CloudWatch Alarms and NIST 800-53 Mapping

Each alarm is backed by a CloudWatch Metric Filter applied to the CloudTrail log group (`/aws/cloudtrail/management-events`). When the metric exceeds the threshold, the alarm transitions to `ALARM` state and publishes to the SNS topic.

| Alarm Name | Metric Filter Pattern | Purpose | NIST 800-53 Control |
|---|---|---|---|
| `alarm-root-account-usage` | `{ $.userIdentity.type = "Root" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != "AwsServiceEvent" }` | Detect any use of the root account, which should never be used for routine operations | AC-2, AC-6, IA-2 |
| `alarm-console-signin-without-mfa` | `{ $.eventName = "ConsoleLogin" && $.additionalEventData.MFAUsed = "No" }` | Detect console sign-in attempts that bypass MFA, indicating misconfigured SSO or direct IAM user access | IA-2(1), IA-2(2) |
| `alarm-unauthorized-api-calls` | `{ ($.errorCode = "AccessDenied") || ($.errorCode = "UnauthorizedOperation") }` | Detect patterns of authorization failures that may indicate credential misuse or lateral movement attempts | AC-3, SI-4 |
| `alarm-iam-policy-changes` | `{ ($.eventName = DeleteGroupPolicy) || ($.eventName = DeleteRolePolicy) || ($.eventName = PutGroupPolicy) || ($.eventName = PutRolePolicy) || ($.eventName = AttachGroupPolicy) || ($.eventName = DetachGroupPolicy) || ($.eventName = AttachRolePolicy) || ($.eventName = DetachRolePolicy) }` | Detect modifications to IAM policies that could widen permissions or introduce privilege escalation paths | AC-2, AC-6, CM-2 |
| `alarm-cloudtrail-config-changes` | `{ ($.eventName = CreateTrail) || ($.eventName = UpdateTrail) || ($.eventName = DeleteTrail) || ($.eventName = StartLogging) || ($.eventName = StopLogging) }` | Detect any attempt to disable or modify the CloudTrail configuration, which could be used to cover attacker tracks | AU-2, AU-6, AU-9 |
| `alarm-s3-bucket-policy-changes` | `{ ($.eventSource = s3.amazonaws.com) && (($.eventName = PutBucketAcl) || ($.eventName = PutBucketPolicy) || ($.eventName = PutBucketCors) || ($.eventName = PutBucketLifecycle) || ($.eventName = DeleteBucketPolicy)) }` | Detect changes to S3 bucket policies or ACLs that could expose data publicly or weaken access controls | AC-3, SC-28, CM-2 |
| `alarm-vpc-changes` | `{ ($.eventName = CreateVpc) || ($.eventName = DeleteVpc) || ($.eventName = ModifyVpcAttribute) || ($.eventName = AcceptVpcPeeringConnection) || ($.eventName = CreateVpcPeeringConnection) || ($.eventName = DeleteVpcPeeringConnection) }` | Detect unapproved VPC configuration changes that could alter network segmentation boundaries | SC-7, CM-2 |
| `alarm-security-group-changes` | `{ ($.eventName = AuthorizeSecurityGroupIngress) || ($.eventName = AuthorizeSecurityGroupEgress) || ($.eventName = RevokeSecurityGroupIngress) || ($.eventName = RevokeSecurityGroupEgress) || ($.eventName = CreateSecurityGroup) || ($.eventName = DeleteSecurityGroup) }` | Detect changes to security group rules that may open unintended network paths to resources | SC-7, CM-2, CM-6 |
| `alarm-nacl-changes` | `{ ($.eventName = CreateNetworkAcl) || ($.eventName = CreateNetworkAclEntry) || ($.eventName = DeleteNetworkAcl) || ($.eventName = DeleteNetworkAclEntry) || ($.eventName = ReplaceNetworkAclEntry) || ($.eventName = ReplaceNetworkAclAssociation) }` | Detect changes to Network ACLs that may weaken subnet-level traffic filtering | SC-7, CM-2 |
| `alarm-kms-key-deletion` | `{ ($.eventSource = kms.amazonaws.com) && (($.eventName = DisableKey) || ($.eventName = ScheduleKeyDeletion)) }` | Detect KMS key disablement or deletion, which could render encrypted data permanently inaccessible | SC-28, CP-9, AU-9 |
| `alarm-guardduty-high-severity-finding` | `{ $.detail.severity >= 7 }` | (EventBridge → CloudWatch metric) Detect high-severity GuardDuty findings requiring immediate investigation | SI-4, IR-4, IR-5 |
| `alarm-config-compliance-change` | `{ ($.eventSource = config.amazonaws.com) && ($.eventName = PutEvaluations) }` | Detect AWS Config recording a non-compliant resource evaluation, triggering review of drift from baseline | CM-2, CM-6, CM-7 |

---

## Security Hub Integration

AWS Security Hub is enabled with the following standards:
- **NIST SP 800-53 Rev 5** — Primary compliance framework.
- **CIS AWS Foundations Benchmark v1.4.0** — Operational security best practices.
- **AWS Foundational Security Best Practices** — AWS-curated control set.

Findings from GuardDuty, AWS Config, and IAM Access Analyzer are automatically ingested into Security Hub. Custom actions route `CRITICAL` and `HIGH` severity findings to the SNS topic for immediate notification. A weekly automated Security Hub findings report is generated via a Lambda function and delivered to the security team's email distribution list.

## Log Archive Integrity

The S3 log archive bucket is protected by:
- **S3 Object Lock** (Compliance mode, 7-year retention) on CloudTrail and Config delivery prefixes, preventing any principal — including root — from deleting or overwriting log objects before the retention period expires.
- **MFA Delete** enabled on the bucket, requiring MFA for any version deletion.
- **Bucket versioning** on all prefixes to protect against accidental overwrites.
- **Server-side encryption** with a dedicated KMS CMK whose key policy denies `kms:ScheduleKeyDeletion` to all non-administrator principals.
- **S3 Public Access Block** at both the bucket and account level.
