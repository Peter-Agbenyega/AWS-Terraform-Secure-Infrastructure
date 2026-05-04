# Threat Model — STRIDE Analysis

This document applies the STRIDE methodology (Spoofing, Tampering, Repudiation, Information Disclosure, Denial of Service, Elevation of Privilege) to the AWS Secure Infrastructure provisioned by this Terraform project. Rather than cataloguing attack narratives, each entry is framed as a control objective paired with the mitigations implemented and the corresponding NIST 800-53 controls. The goal is to provide assurance that the architecture has been designed with explicit, traceable security controls for each threat category.

---

## Trust Boundaries

```mermaid
graph TD
    subgraph External["External (Internet)"]
        User["End User / Client"]
        Attacker["Untrusted Traffic"]
    end

    subgraph DMZ["DMZ — Public Subnets"]
        WAF["AWS WAF"]
        ALB["Application Load Balancer"]
    end

    subgraph AppZone["Application Zone — Private Subnets"]
        EC2["EC2 Auto Scaling Group"]
        SG["Security Groups"]
    end

    subgraph DataZone["Data Zone"]
        S3["S3 Buckets (versioned, encrypted)"]
        KMS["AWS KMS (CMK)"]
    end

    subgraph MgmtZone["Management Zone"]
        IAM["IAM Roles & Policies"]
        CT["CloudTrail"]
        CFG["AWS Config"]
        CW["CloudWatch / Alarms"]
    end

    User -->|HTTPS| WAF
    Attacker -->|Blocked/Filtered| WAF
    WAF --> ALB
    ALB -->|Internal only| EC2
    EC2 -->|IAM Role| S3
    S3 -->|Envelope encryption| KMS
    EC2 -->|VPC Endpoints| MgmtZone
    MgmtZone -.->|Audit & Compliance| DataZone
    MgmtZone -.->|Policy Enforcement| AppZone
```

---

## STRIDE Analysis

### 1. Spoofing

Spoofing threats relate to the ability to assert an identity that has not been legitimately granted. Controls in this infrastructure ensure that every principal — human or machine — must authenticate through verified mechanisms before any access is granted.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Unauthorized identity assertion | IAM, EC2 Instance Profiles | Ensure only authorized IAM principals can assume roles or obtain credentials | EC2 instances use scoped IAM instance profiles; no long-lived access keys are provisioned; IAM roles enforce `sts:AssumeRole` trust policies with explicit principal constraints | IA-2, IA-5, AC-2 | `aws_iam_role`, `aws_iam_instance_profile` resources with constrained `assume_role_policy` |
| Credential compromise | ALB, WAF, CloudTrail | Prevent unauthorized use of leaked or stolen credentials from reaching internal services | AWS WAF rules filter malformed or anomalous request signatures at the perimeter; CloudTrail captures all API authentication events for post-incident review; MFA enforcement is applied to console access via IAM password policy | IA-5(1), AU-2, SI-4 | `aws_wafv2_web_acl`, `aws_cloudtrail`, `aws_iam_account_password_policy` |

---

### 2. Tampering

Tampering threats relate to unauthorized modification of data, configuration, or infrastructure state. Controls ensure that all configuration changes are gated, logged, and detectable.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Configuration drift | AWS Config, IAM, Security Groups | Ensure infrastructure configuration remains consistent with the approved Terraform-defined baseline | AWS Config continuously evaluates resource configurations against managed rules; deviations trigger CloudWatch alarms and SNS notifications; all infrastructure changes flow through version-controlled Terraform and are logged via CloudTrail | CM-2, CM-6, SI-7 | `aws_config_configuration_recorder`, `aws_config_rule`, `aws_cloudwatch_metric_alarm` |
| Unauthorized state modification | S3, KMS, Terraform State | Prevent unauthorized alteration of stored data or encryption key material | S3 bucket versioning and Object Lock protect stored objects from modification or deletion; KMS CMKs enforce key usage policies limiting which principals may perform cryptographic operations; S3 access is restricted to specific IAM roles via bucket policy | SC-28, SC-12, SI-7 | `aws_s3_bucket_versioning`, `aws_kms_key` with `policy`, `aws_s3_bucket_policy` |

---

### 3. Repudiation

Repudiation threats relate to the ability of an actor to deny having performed an action. Controls ensure that all significant actions are captured in tamper-evident audit logs with sufficient fidelity for attribution.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Audit log gap | CloudTrail, S3 Log Bucket | Ensure no administrative or data-plane action can occur without a durable, attributable log record | CloudTrail is enabled for all regions with multi-region trails; log file integrity validation is enabled; CloudTrail logs are delivered to a dedicated S3 bucket with server-side encryption and restricted write access | AU-2, AU-9, AU-10 | `aws_cloudtrail` with `enable_log_file_validation = true`, `is_multi_region_trail = true`, dedicated log bucket with restricted policy |
| Unattributed administrative action | IAM, CloudTrail, CloudWatch | Ensure every API call can be attributed to a specific principal and session | IAM enforces unique role-per-function assignments so API calls in CloudTrail map to a single identifiable principal; CloudWatch Logs Insights enables post-incident querying of attributed actions; SNS alerts notify on high-risk API calls | AU-3, AU-6, AC-2 | `aws_cloudwatch_log_group`, `aws_sns_topic`, `aws_cloudwatch_metric_alarm` tied to CloudTrail events |

---

### 4. Information Disclosure

Information Disclosure threats relate to exposure of sensitive data to unauthorized parties. Controls enforce encryption at rest and in transit, strict access boundaries, and least-privilege data access policies.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Sensitive data exposure at rest | S3, KMS | Ensure all stored data is encrypted with customer-managed keys and is inaccessible without explicit authorization | S3 buckets enforce SSE-KMS using a dedicated CMK; bucket policies deny `s3:GetObject` to any principal not in the approved IAM role list; public access is blocked at the bucket and account level | SC-28, SC-12, AC-3 | `aws_s3_bucket_server_side_encryption_configuration`, `aws_kms_key`, `aws_s3_bucket_public_access_block` |
| Data exposure in transit | ALB, EC2, VPC Endpoints | Ensure all data in transit between components is encrypted and that plaintext communication paths are eliminated | ALB is configured with HTTPS-only listeners (TLS 1.2 minimum); HTTP-to-HTTPS redirect policy is enforced; internal EC2 communication routes through VPC endpoints to AWS services, avoiding the public internet; Security Groups deny non-TLS inbound traffic | SC-8, SC-8(1), SC-23 | `aws_lb_listener` with `protocol = "HTTPS"`, `aws_vpc_endpoint`, `aws_security_group` ingress rules |

---

### 5. Denial of Service

Denial of Service threats relate to actions that degrade or eliminate the availability of the system. Controls provide perimeter filtering, resource limits, and automated recovery to preserve service availability.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Service availability impact | WAF, ALB, Auto Scaling | Ensure the system can absorb and respond to abnormal traffic volumes without loss of availability | AWS WAF rate-based rules limit request volume per source IP; ALB distributes load across multiple Availability Zones; EC2 Auto Scaling policies scale capacity in response to demand metrics; CloudWatch alarms notify operators of sustained high-latency or error-rate conditions | SC-5, CP-10, SI-13 | `aws_wafv2_web_acl` with rate-based rules, `aws_autoscaling_group` with multi-AZ `vpc_zone_identifier`, `aws_cloudwatch_metric_alarm` on ALB metrics |
| Resource exhaustion | EC2, S3, KMS | Prevent runaway resource consumption from impairing system components | Auto Scaling maximum capacity limits bound compute expenditure; S3 lifecycle policies prevent unbounded storage growth; KMS request quotas are monitored via CloudWatch; IAM policies restrict which roles may invoke high-frequency KMS operations | SC-5, CM-6, CP-2 | `aws_autoscaling_group` with `max_size`, `aws_s3_bucket_lifecycle_configuration`, `aws_cloudwatch_metric_alarm` on KMS `NumberOfRequestsExceededQuota` |

---

### 6. Elevation of Privilege

Elevation of Privilege threats relate to gaining access or permissions beyond what has been explicitly granted. Controls enforce least-privilege IAM policies, prevent role chaining abuse, and detect anomalous permission use.

| Risk Category | Affected Component | Control Objective | Mitigation Implemented | NIST 800-53 Reference | Terraform Evidence |
|---|---|---|---|---|---|
| Permission escalation through role chaining | IAM Roles, STS | Ensure that no combination of assumable roles can result in a principal obtaining permissions beyond their intended boundary | IAM role trust policies explicitly enumerate permitted principals and do not permit wildcard trust; Permission Boundaries are applied to roles; AWS Config rules detect roles with overly permissive trust policies; CloudTrail captures all `sts:AssumeRole` events | AC-6, AC-6(1), IA-5 | `aws_iam_role` trust policies with explicit `Principal`, `aws_iam_policy` with `aws_iam_role_policy_attachment`, AWS Config managed rule `IAM_NO_INLINE_POLICY_CHECK` |
| Overly permissive default access | EC2 Security Groups, S3 Bucket Policies, IAM | Ensure no resource is accessible by default and that all access is explicitly granted based on business need | Security Groups deny all inbound traffic by default and open only required ports to specific CIDR ranges or security group IDs; S3 bucket policies use explicit `Deny` for unauthorized principals; IAM policies use `Deny` with `NotPrincipal` where appropriate; AWS Config rule `RESTRICTED_INCOMING_TRAFFIC` monitors Security Group posture | AC-3, AC-6(2), CM-7 | `aws_security_group` with no open `0.0.0.0/0` ingress except port 443 via WAF/ALB, `aws_s3_bucket_policy` with explicit denies, `aws_config_rule` for `RESTRICTED_INCOMING_TRAFFIC` |

---

## Residual Risk

Despite the layered controls described above, the following residual risks are accepted and monitored:

1. **Third-party dependency exposure.** Application code running on EC2 may introduce vulnerabilities through third-party libraries not managed by this infrastructure layer. Mitigation is delegated to application-level dependency scanning (e.g., AWS Inspector or external SAST/SCA pipelines) outside the scope of this Terraform project. Monitored via AWS Inspector findings forwarded to the Security Hub.

2. **Insider threat from privileged IAM users.** An IAM principal with break-glass or administrative access could take actions within their granted permissions that are harmful. This risk is accepted under the assumption that organizational controls (background checks, access reviews, separation of duties) are in place. All actions by such principals are captured in CloudTrail and reviewed periodically via AWS Config conformance packs.

3. **KMS key availability dependency.** All encrypted data is inaccessible if the KMS CMK is deleted or disabled. Key deletion requires a mandatory 7-day waiting period and is monitored by a CloudWatch alarm on `aws/kms` `KeyDeletion` events, with SNS notification to the security operations team.

4. **WAF rule coverage gaps.** Custom application-layer attack patterns not yet covered by the configured WAF managed rule groups represent a residual exposure. These gaps are reviewed on a quarterly basis as AWS Managed Rules are updated and as application functionality evolves.

Residual risks are tracked in the project risk register and reviewed as part of the quarterly security review cycle.
