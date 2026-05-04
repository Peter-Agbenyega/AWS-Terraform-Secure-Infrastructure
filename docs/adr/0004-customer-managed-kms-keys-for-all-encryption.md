# ADR 0004: Customer-Managed KMS Keys for All Encryption at Rest

## Status

Accepted

## Context

Encryption at rest is required for all data stores in scope. AWS offers two levels of key management:

- **AWS-managed keys (aws/service)**: Zero operational overhead, but AWS controls the key material, rotation schedule, and key policy. The customer cannot restrict which principals use the key, disable the key in response to a security incident, or audit key usage beyond what AWS exposes. This does not meet NIST SP 800-53 controls **SC-12 (Cryptographic Key Establishment and Management)** or **SC-13 (Cryptographic Protection)** at the moderate/high baseline, both of which require organizational control over key material.
- **Customer-managed KMS keys (CMKs)**: The customer owns the key policy, controls key rotation, can selectively disable or schedule deletion, and receives granular CloudTrail audit events for every API call that uses the key. Meets SC-12 and SC-13 requirements.

Data stores requiring encryption at rest in this architecture:

- S3 buckets (state backend, CloudTrail logs, access logs)
- EBS volumes attached to EC2 instances
- CloudWatch Log Groups
- CloudTrail trails
- Secrets Manager secrets
- RDS instances (if added in future)

## Decision

All encryption at rest will use **customer-managed KMS keys**, provisioned in `modules/kms/main.tf` via `aws_kms_key` and `aws_kms_alias` resources. Key design decisions:

1. **Key-per-data-domain**: Separate CMKs are created for S3, EBS, CloudWatch Logs, and CloudTrail. This limits the blast radius if a key policy is misconfigured and allows independent key lifecycle management per domain.
2. **Automatic annual rotation**: All keys have `enable_key_rotation = true`, which rotates the underlying key material annually. The key ARN and alias remain stable, so no application changes are required on rotation.
3. **Restrictive key policies**: Key policies follow the principle of least privilege, granting `kms:Decrypt` and `kms:GenerateDataKey` only to the specific IAM roles and AWS service principals that require them. The root account retains administrative access for break-glass scenarios.
4. **Deletion window**: All keys have a minimum `deletion_window_in_days = 30` to provide a recovery window if a key is accidentally scheduled for deletion.

## Consequences

**Positive:**
- Full organizational control over key lifecycle: create, rotate, disable, and delete on the organization's schedule.
- Granular CloudTrail audit trail for every encrypt/decrypt operation, enabling detection of unauthorized access to protected data.
- Meets NIST SC-12 and SC-13 at the moderate baseline and satisfies common compliance frameworks (PCI-DSS, HIPAA, SOC 2).
- Key-per-domain isolation limits the impact of a key compromise to a single data domain.

**Negative / Trade-offs:**
- Each CMK costs approximately $1.00 USD per month plus $0.03 per 10,000 API calls. With 5+ keys, monthly KMS costs will be $5-20 depending on API call volume.
- Key policies must be maintained in `modules/kms/main.tf`; adding a new service that needs encryption requires a policy update and Terraform apply.
- Accidental key deletion or policy lockout (removing all decrypt permissions) can render encrypted data inaccessible. The 30-day deletion window mitigates but does not eliminate this risk.
- Developers testing locally cannot use CMKs without appropriate IAM permissions, requiring careful environment configuration.
