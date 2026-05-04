# ADR 0007: CloudTrail, AWS Config, GuardDuty, and Security Hub Baseline

## Status

Accepted

## Context

Comprehensive logging and continuous monitoring are required by multiple NIST SP 800-53 controls:

- **AU-2 (Event Logging)**: The organization must identify the types of events that the system is capable of logging.
- **AU-12 (Audit Record Generation)**: The system must generate audit records for the events defined in AU-2.
- **SI-4 (System Monitoring)**: The organization must monitor the system to detect attacks and indicators of potential attacks.

Without a structured logging and monitoring baseline, the organization cannot demonstrate compliance, detect active threats in a reasonable timeframe, or reconstruct the sequence of events following a security incident. The team evaluated enabling each service independently versus establishing all four as a coordinated baseline:

- **CloudTrail alone**: Provides API-level audit logs but no real-time threat detection or configuration compliance assessment.
- **CloudTrail + Config**: Adds configuration change history and compliance rules but no behavioral threat detection.
- **Full baseline (CloudTrail + Config + GuardDuty + Security Hub)**: Provides audit logging, configuration compliance, ML-based threat detection, and a unified findings dashboard. Matches the AWS Security Reference Architecture recommendation for a secure landing zone.

## Decision

All four services are enabled and configured together in `modules/logging_monitoring/main.tf`:

1. **CloudTrail** (`aws_cloudtrail`): Multi-region trail with `is_multi_region_trail = true`, `enable_log_file_validation = true` (tamper detection via SHA-256 digest files), and `kms_key_id` referencing the CloudTrail-domain CMK from ADR 0004. Management and data events are logged. Trail logs are delivered to a dedicated S3 bucket with access logging enabled and a lifecycle policy that transitions logs to S3 Glacier after 90 days.

2. **AWS Config** (`aws_config_configuration_recorder`, `aws_config_delivery_channel`): All resource types are recorded. The **NIST SP 800-53 Rev 5 conformance pack** is deployed via `aws_config_conformance_pack`, providing approximately 200 managed rules mapped to NIST controls. Non-compliant resources generate Config findings surfaced in Security Hub.

3. **GuardDuty** (`aws_guardduty_detector`): Enabled in all regions with S3 protection (`datasources { s3_logs { enable = true } }`) and, where available, EKS and Malware Protection features. GuardDuty findings of severity >= 4.0 (MEDIUM and above) trigger an EventBridge rule that publishes to an SNS topic for alerting.

4. **Security Hub** (`aws_securityhub_account`, `aws_securityhub_standards_subscription`): Enabled with the **NIST SP 800-53** and **CIS AWS Foundations Benchmark** standards. GuardDuty, Config, and Inspector findings are automatically ingested. A custom Security Hub insight tracks unresolved HIGH/CRITICAL findings by account and region.

## Consequences

**Positive:**
- CloudTrail log file validation detects tampering, satisfying AU-9 (Protection of Audit Information).
- The NIST conformance pack provides continuous, automated compliance assessment against the same control framework used for manual audits, reducing audit preparation effort significantly.
- GuardDuty's ML-based behavioral detection identifies threats (credential exfiltration, crypto mining, C2 communication) that signature-based tools miss, fulfilling SI-4.
- Security Hub provides a single pane of glass across all finding sources, enabling the security team to prioritize and track remediation without switching between services.

**Negative / Trade-offs:**
- Combined logging service costs (CloudTrail, Config, GuardDuty, Security Hub) will add $50-200/month depending on account activity and resource count. CloudTrail data event logging for high-traffic S3 buckets can significantly increase this estimate.
- GuardDuty and Security Hub generate findings that require triage. Without a defined alert-response runbook and regular review cadence, findings will accumulate and lose signal value.
- The NIST conformance pack includes rules that may fire on intentional architectural choices (e.g., internet-facing load balancers). Each suppression or exception must be documented to maintain audit defensibility.
- Multi-region CloudTrail and GuardDuty enablement must be managed carefully; regions enabled after initial deployment require explicit Terraform resources or a multi-region provider configuration to avoid gaps in coverage.
