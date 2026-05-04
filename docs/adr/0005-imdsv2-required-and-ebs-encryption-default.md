# ADR 0005: IMDSv2 Required and EBS Encryption Default on All EC2 Instances

## Status

Accepted

## Context

Two separate but related EC2 hardening requirements are addressed together because both are configured at the launch template level:

**IMDSv1 risk**: The EC2 Instance Metadata Service version 1 (IMDSv1) uses a simple HTTP GET to `http://169.254.169.254/latest/meta-data/` with no authentication. Server-Side Request Forgery (SSRF) vulnerabilities in application code can be exploited to retrieve instance metadata, including temporary IAM credentials associated with the instance profile. This attack vector has been used in several high-profile cloud breaches. IMDSv2 mitigates this by requiring a session-oriented PUT request with a TTL-bounded token before any metadata can be retrieved, making SSRF-based credential theft significantly more difficult. The **CIS AWS Foundations Benchmark v1.5, control 5.6** explicitly requires IMDSv2.

**EBS encryption**: Unencrypted EBS volumes risk data exposure if a snapshot is shared accidentally, a volume is detached and reattached to a different instance, or raw storage media is accessed during hardware decommissioning. AWS does not encrypt EBS volumes by default unless the account-level default encryption setting is enabled or the launch template specifies encryption explicitly.

## Decision

All EC2 instances and Auto Scaling Groups are launched from **launch templates** defined in `modules/ec2_asg/main.tf` using the `aws_launch_template` resource, with the following mandatory settings:

1. **IMDSv2 enforcement**:
   ```hcl
   metadata_options {
     http_endpoint               = "enabled"
     http_tokens                 = "required"
     http_put_response_hop_limit = 1
   }
   ```
   Setting `http_tokens = "required"` disables IMDSv1 entirely. A hop limit of `1` prevents containerized workloads from forwarding metadata requests beyond the host network namespace, closing a secondary attack vector.

2. **EBS root volume encryption**:
   ```hcl
   block_device_mappings {
     device_name = "/dev/xvda"
     ebs {
       encrypted   = true
       kms_key_id  = var.ebs_kms_key_arn
       volume_type = "gp3"
     }
   }
   ```
   The KMS key ARN references the EBS-domain CMK provisioned by `modules/kms/main.tf` (see ADR 0004), ensuring customer-managed key protection.

3. The account-level EBS encryption default (`aws_ebs_encryption_by_default`) is also enabled as a defense-in-depth measure to catch any resources created outside of managed launch templates.

## Consequences

**Positive:**
- IMDSv2 requirement closes the SSRF-to-credential-theft attack chain documented in CIS AWS 5.6.
- A hop limit of 1 provides additional container escape protection at no additional cost.
- EBS encryption with CMK ensures data at rest on all instance volumes is protected and auditable (see ADR 0004).
- Both settings are enforced at the infrastructure level; application teams cannot inadvertently disable them.

**Negative / Trade-offs:**
- Legacy applications or agents that rely on IMDSv1-style unauthenticated metadata requests will break. Teams must update any such tooling before migrating to managed launch templates. AWS provides a CloudWatch metric (`MetadataNoToken`) to identify IMDSv1 usage before enforcement.
- The additional `PutMetadataToken` API call adds a negligible overhead to instance startup scripts that retrieve metadata.
- EBS CMK encryption requires that the EC2 service principal has `kms:CreateGrant` on the EBS key; missing this permission will cause instance launch failures that can be difficult to diagnose initially.
