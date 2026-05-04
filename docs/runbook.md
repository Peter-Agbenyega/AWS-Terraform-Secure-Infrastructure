# Operational Runbook

**Project:** AWS Terraform Secure Infrastructure
**Last Updated:** 2025-05-03
**Owner:** Platform / Security Engineering

---

## Table of Contents

1. [Overview](#overview)
2. [Escalation Contacts](#escalation-contacts)
3. [CloudWatch Alarm Response](#cloudwatch-alarm-response)
   - [Root Account Usage](#alarm-root-account-usage)
   - [Unauthorized API Calls](#alarm-unauthorized-api-calls)
   - [Security Group Changes](#alarm-security-group-changes)
   - [Network ACL Changes](#alarm-network-acl-changes)
   - [CloudTrail Configuration Changes](#alarm-cloudtrail-configuration-changes)
   - [IAM Policy Changes](#alarm-iam-policy-changes)
   - [S3 Bucket Policy Changes](#alarm-s3-bucket-policy-changes)
   - [Console Login Without MFA](#alarm-console-login-without-mfa)
4. [Terraform Rollback Procedure](#terraform-rollback-procedure)
5. [GuardDuty Finding Investigation](#guardduty-finding-investigation)

---

## Overview

This runbook describes first-response procedures for operational and security events in the AWS Terraform Secure Infrastructure environment. It is intended for on-call engineers who receive alerts via SNS/PagerDuty.

**Severity Levels:**

| Severity | Description | Response Time |
|----------|-------------|---------------|
| P1 – Critical | Active breach or complete service outage | 15 minutes |
| P2 – High | Security control failure or partial outage | 1 hour |
| P3 – Medium | Suspicious activity, no confirmed impact | 4 hours |
| P4 – Low | Informational, configuration drift | Next business day |

---

## Escalation Contacts

| Role | Contact |
|------|---------|
| Primary On-Call Engineer | {{ONCALL_CONTACT}} |
| Security Team Lead | {{ONCALL_CONTACT}} |
| AWS Account Owner | {{ONCALL_CONTACT}} |
| AWS Support (if Biz/Enterprise) | https://console.aws.amazon.com/support/home |

> Replace `{{ONCALL_CONTACT}}` with the actual PagerDuty rotation, Slack handle, or phone number for your team before using this runbook in production.

---

## CloudWatch Alarm Response

All alarms trigger SNS notifications. Log into the AWS Console or use the AWS CLI to investigate.

### Alarm: Root Account Usage

**What it means:**
The AWS root account (the email address used to create the AWS account) was used to sign in to the console or make an API call. Root account usage is almost never required for day-to-day operations and is a strong indicator of either a misconfigured automation or a compromised credential.

**Severity:** P1 – Critical

**First-response steps:**

1. Confirm the alert is genuine via CloudTrail:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=Username,AttributeValue=root \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ) \
     --region us-east-1
   ```
2. Check the source IP address in the event. If it is not a known corporate IP, treat this as a confirmed breach.
3. If breach is suspected:
   - Immediately change the root account password.
   - Rotate all root account MFA devices.
   - Review all IAM users and access keys created in the last 24 hours.
   - Open a P1 incident and page {{ONCALL_CONTACT}}.
4. If the source is an internal automation:
   - Identify and update the automation to use an IAM role instead of root credentials.
   - Document the finding and remediate within 24 hours.

---

### Alarm: Unauthorized API Calls

**What it means:**
CloudTrail has recorded API calls that returned an `AccessDenied` or `UnauthorizedOperation` error at a rate exceeding the alarm threshold. This may indicate a compromised IAM credential attempting to enumerate or access resources it should not.

**Severity:** P2 – High

**First-response steps:**

1. Identify the source identity and IP:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=AccessDenied \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ) \
     --region us-east-1
   ```
2. Review the `userIdentity` field in each event to identify the IAM entity involved.
3. Check whether the IAM entity has recently been modified or whether new access keys were created:
   ```bash
   aws iam list-access-keys --user-name <username>
   aws iam get-user --user-name <username>
   ```
4. If the entity is not recognized or the activity pattern looks automated (rapid successive calls), disable the access key immediately:
   ```bash
   aws iam update-access-key --access-key-id <key-id> --status Inactive --user-name <username>
   ```
5. Escalate to {{ONCALL_CONTACT}} with the CloudTrail event IDs.

---

### Alarm: Security Group Changes

**What it means:**
An EC2 security group was created, modified, or deleted. Unauthorized security group changes can open unintended network paths into private infrastructure.

**Severity:** P2 – High

**First-response steps:**

1. Identify the change:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=AuthorizeSecurityGroupIngress \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
   Also check: `RevokeSecurityGroupIngress`, `CreateSecurityGroup`, `DeleteSecurityGroup`.
2. Review the `requestParameters` to identify which security group was changed and what rule was added.
3. If the change was not authorized via the Terraform change process (i.e., no associated pull request or Terraform run):
   - Revert the security group rule via the console or CLI.
   - Rotate the credentials of the IAM entity that made the change.
4. Re-run `terraform plan` to confirm no configuration drift (see [Terraform Rollback Procedure](#terraform-rollback-procedure)).
5. Document the incident.

---

### Alarm: Network ACL Changes

**What it means:**
A VPC Network ACL entry was created, replaced, or deleted. Network ACLs are stateless and changes can silently allow or block large swaths of traffic.

**Severity:** P2 – High

**First-response steps:**

1. Look up the event in CloudTrail:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=CreateNetworkAclEntry \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
   Also check: `ReplaceNetworkAclEntry`, `DeleteNetworkAclEntry`.
2. Identify which NACL and which subnet it affects.
3. Review the `requestParameters` for the rule number, CIDR, port range, and allow/deny action.
4. If the change is not recognized, revert immediately via the console.
5. Run `terraform plan` to quantify drift and reapply if needed.

---

### Alarm: CloudTrail Configuration Changes

**What it means:**
CloudTrail was stopped, deleted, or its log file validation or S3 bucket was modified. This is a common attacker tactic to disable audit logging before or during a breach.

**Severity:** P1 – Critical

**First-response steps:**

1. Immediately check CloudTrail status:
   ```bash
   aws cloudtrail get-trail-status --name <trail-name> --region us-east-1
   ```
2. If logging has been stopped, restart it:
   ```bash
   aws cloudtrail start-logging --name <trail-name>
   ```
3. Check who made the change:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=StopLogging \
     --start-time $(date -u -d '2 hours ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
4. Any confirmed disabling of CloudTrail must be treated as a P1 incident. Escalate immediately to {{ONCALL_CONTACT}}.
5. Restore Terraform state and reapply the `logging_monitoring` module to restore configuration.

---

### Alarm: IAM Policy Changes

**What it means:**
An IAM policy, role, user, or group was created or modified. This can indicate privilege escalation attempts.

**Severity:** P2 – High

**First-response steps:**

1. Look up recent IAM events:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventSource,AttributeValue=iam.amazonaws.com \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
2. Focus on: `CreatePolicy`, `AttachRolePolicy`, `PutRolePolicy`, `CreateRole`, `AttachUserPolicy`.
3. Review the specific policy document in the event `requestParameters`.
4. If the change grants `sts:AssumeRole` or `*` actions to unexpected principals, remove the policy attachment immediately.
5. Confirm changes are tracked in Terraform and no out-of-band modifications were made.

---

### Alarm: S3 Bucket Policy Changes

**What it means:**
An S3 bucket policy was modified. A misconfigured bucket policy can expose sensitive data publicly.

**Severity:** P2 – High

**First-response steps:**

1. Identify the bucket and the new policy:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=PutBucketPolicy \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
2. Review the current policy on the affected bucket:
   ```bash
   aws s3api get-bucket-policy --bucket <bucket-name>
   ```
3. Check if `"Principal": "*"` appears without a restrictive `Condition`. If so, this is a public exposure risk.
4. Immediately revert to the last known-good policy (from Terraform state) if the change is unauthorized.
5. Confirm S3 Block Public Access is still enabled:
   ```bash
   aws s3api get-public-access-block --bucket <bucket-name>
   ```

---

### Alarm: Console Login Without MFA

**What it means:**
A user authenticated to the AWS Management Console without using multi-factor authentication. All human console logins should require MFA in a production environment.

**Severity:** P3 – Medium

**First-response steps:**

1. Identify the user:
   ```bash
   aws cloudtrail lookup-events \
     --lookup-attributes AttributeKey=EventName,AttributeValue=ConsoleLogin \
     --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
   ```
   Filter for events where `additionalEventData.MFAUsed` equals `No`.
2. Contact the user to confirm the login was legitimate.
3. Enforce MFA on the user's IAM account:
   ```bash
   aws iam create-virtual-mfa-device ...
   ```
   Or update the IAM policy attached to the user to deny all actions unless `aws:MultiFactorAuthPresent` is `true`.
4. If the login was not performed by the known user, treat as a compromised credential: disable the IAM user immediately and escalate.

---

## Terraform Rollback Procedure

Use this procedure when a `terraform apply` has caused unintended changes that need to be reverted to a previous known-good state.

### Prerequisites

- Access to the S3 remote state bucket.
- Access to the DynamoDB state lock table.
- Terraform >= 1.6.0 installed.
- Valid AWS credentials with permissions to manage all resources in scope.

### Step 1: Identify the Previous State Version

The state file is versioned in S3. List previous versions:

```bash
aws s3api list-object-versions \
  --bucket <your-state-bucket> \
  --prefix <your-state-key>
```

Note the `VersionId` of the version you want to restore.

### Step 2: Download the Previous State

```bash
aws s3api get-object \
  --bucket <your-state-bucket> \
  --key <your-state-key> \
  --version-id <previous-version-id> \
  terraform.tfstate.backup
```

### Step 3: Inspect the Previous State (Dry Run)

Do not apply yet. Review what Terraform would change:

```bash
terraform init
terraform plan -state=terraform.tfstate.backup
```

Review the plan output carefully. Confirm that the proposed changes represent a genuine rollback and not additional unintended drift.

### Step 4: Apply the Rollback

Once the plan is confirmed:

```bash
terraform apply -state=terraform.tfstate.backup
```

Terraform will ask for confirmation. Type `yes` only after reviewing the plan a second time.

### Step 5: Push the Restored State

After a successful apply, push the restored state back to remote:

```bash
terraform state push terraform.tfstate.backup
```

### Step 6: Verify

Run `terraform plan` against the restored state. The output should show `No changes. Infrastructure is up-to-date.`

```bash
terraform plan
```

### Notes

- If the DynamoDB lock is stuck (e.g., a previous apply was interrupted), release it manually:
  ```bash
  aws dynamodb delete-item \
    --table-name <lock-table-name> \
    --key '{"LockID": {"S": "<your-state-key>"}}'
  ```
- Always create a backup of the current state before any rollback operation.
- Rollbacks involving KMS key deletions are not reversible. Treat KMS key destruction as a P1 event.

---

## GuardDuty Finding Investigation

### Accessing Findings

```bash
# List active findings, sorted by severity (HIGH first)
aws guardduty list-findings \
  --detector-id $(aws guardduty list-detectors --query 'DetectorIds[0]' --output text) \
  --finding-criteria '{"Criterion": {"severity": {"Gte": 7}}}' \
  --sort-criteria '{"AttributeName": "severity", "OrderBy": "DESC"}'
```

### Getting Finding Details

```bash
DETECTOR_ID=$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)
aws guardduty get-findings \
  --detector-id $DETECTOR_ID \
  --finding-ids <finding-id>
```

### Common Finding Types and Response

| Finding Type | Meaning | First Response |
|-------------|---------|----------------|
| `UnauthorizedAccess:IAMUser/MaliciousIPCaller` | API calls from a known malicious IP | Disable the access key; investigate the IAM user |
| `Recon:EC2/PortProbeUnprotectedPort` | Port scanning against an EC2 instance | Review security group rules; check instance for compromise |
| `CryptoCurrency:EC2/BitcoinTool.B` | Crypto mining activity on an EC2 instance | Isolate the instance; create a forensic snapshot; terminate |
| `Backdoor:EC2/XORDDOS` | EC2 instance communicating with a C2 server | Isolate immediately; forensic snapshot; terminate |
| `UnauthorizedAccess:EC2/SSHBruteForce` | Brute-force SSH attempts | Confirm security group restricts port 22; rotate SSH keys |
| `Policy:S3/BucketPublicAccessGranted` | S3 bucket made public | Revert bucket policy; enable Block Public Access |
| `Stealth:IAMUser/CloudTrailLoggingDisabled` | CloudTrail was disabled | Re-enable immediately; investigate IAM entity; escalate |

### Investigation Workflow

1. **Classify:** Read the finding type, severity, and affected resource.
2. **Contextualize:** Cross-reference with CloudTrail events around the same timestamp.
3. **Contain:** Depending on severity, isolate the affected resource (detach from ASG, modify security group to deny all egress, or disable the IAM key).
4. **Collect:** Create an EC2 snapshot or export CloudTrail logs before terminating anything.
5. **Eradicate:** Remove the compromised resource or credential.
6. **Recover:** Provision a clean replacement using Terraform.
7. **Document:** Record the finding ID, timeline, actions taken, and root cause.

### Archiving a Finding

Once investigated and remediated, archive the finding to reduce noise:

```bash
aws guardduty archive-findings \
  --detector-id $DETECTOR_ID \
  --finding-ids <finding-id>
```

> Do not archive findings that are under active investigation or pending post-mortem review.
