# Executive Order 14028 Alignment

Executive Order 14028, "Improving the Nation's Cybersecurity" (May 12, 2021), establishes
requirements that modernize federal government cybersecurity practices, enhance software supply
chain security, and improve detection of vulnerabilities and incidents. While this project is a
publicly released open-source reference architecture rather than a federal system, it is designed
to fully satisfy the technical requirements of EO 14028 and serves as a model for
enterprise-grade secure cloud infrastructure. This document maps the specific technical mandates
of Sections 3, 4, and 7 of EO 14028 to concrete Terraform modules, CI/CD configurations, and
operational controls in this repository.

This alignment is directly relevant to demonstrating national importance: this project advances
U.S. cybersecurity posture by providing a replicable, standards-aligned, fully automated secure
infrastructure pattern that federal agencies and critical-infrastructure operators can adopt to
meet EO 14028 mandates — a contribution of substantial benefit to the national interest.

---

## Section 3 — Modernizing Federal Government Cybersecurity

Section 3 of EO 14028 requires federal agencies to adopt Zero Trust Architecture, migrate to
secure cloud services, implement multi-factor authentication and encryption, and improve visibility
through logging and centralized security operations.

### 3(b)(i) — Adopt Zero Trust Architecture

**EO Requirement:** Agencies shall develop a plan to implement Zero Trust Architecture and must
begin immediately implementing multi-factor authentication and encryption.

**Project Implementation:**

This project implements Zero Trust Architecture principles across every layer of the stack.

*Identity never trusted implicitly:* No component in this project relies on network location for
implicit trust. EC2 instances must authenticate to AWS APIs using STS-issued temporary credentials
from the IAM instance profile role (`aws_iam_role.ec2_instance_profile`, `modules/iam/main.tf`).
GitHub Actions CI/CD workflows authenticate via OIDC federation
(`aws_iam_openid_connect_provider.github_actions`) with claims restricted to a specific
organization and repository, providing cryptographically verifiable identity for every pipeline
run. The human-user permissions boundary (`aws_iam_policy.human_user_boundary`) structurally
prevents any long-term credential from being issued to human users.

*Least-privilege access enforced:* IAM policies are scoped to the minimum required actions on
the minimum required resources. The EC2 instance profile is limited to specific S3 bucket ARNs
and KMS key ARNs (`data.aws_iam_policy_document.ec2_custom`). The CI/CD role is limited to
Terraform state operations (`data.aws_iam_policy_document.ci_cd_terraform`). No wildcard resource
ARNs are used beyond AWS-mandated exceptions.

*Assume breach posture:* GuardDuty (`aws_guardduty_detector.main`, `modules/logging_monitoring/main.tf`)
operates continuously on the assumption that threats exist inside the network. Eleven CloudWatch
metric filters and alarms detect lateral movement indicators (unauthorized API calls, IAM policy
changes, root usage). VPC Flow Logs capture all intra-VPC traffic. Security Hub provides
centralized finding correlation.

*Micro-segmentation:* Security groups implement workload-level micro-segmentation. The application
SG accepts traffic only from the ALB SG on port 443 — no other source, no other port. The default
VPC security group is locked to zero rules (`aws_default_security_group.default`,
`modules/vpc/main.tf`). Private subnets isolate compute instances from direct internet exposure.

*Encryption everywhere:* All data in transit uses TLS 1.2+ enforced by the ALB SSL policy
(`ELBSecurityPolicy-TLS13-1-2-2021-06`) and S3 `DenyNonTLS` bucket policies. All data at rest
uses KMS CMKs across S3, EBS, CloudWatch Logs, and SNS.

### 3(b)(ii) — Centralized and Streamlined Access to Cybersecurity Data

**EO Requirement:** Agencies shall adopt security best practices, advance toward Zero Trust
Architecture, accelerate migration to secure cloud services, and centralize and streamline
access to cybersecurity data to drive analytics for identifying and managing risks.

**Project Implementation:**

Security data is consolidated into a unified observability architecture. CloudTrail streams all
API events to a CloudWatch Logs group (`/aws/cloudtrail/<project>-<env>`, 365-day retention,
KMS-encrypted) and to an encrypted S3 bucket for long-term archival
(`modules/logging_monitoring/main.tf`). VPC Flow Logs stream all network events to a separate
CloudWatch Logs group (`/aws/vpc/flow-logs/<project>-<env>`, 365-day retention,
`modules/vpc/main.tf`). S3 access logs are aggregated to the designated log bucket
(`modules/s3_secure/main.tf`). Security Hub serves as the centralized finding aggregator, ingesting
findings from GuardDuty, IAM Access Analyzer, and AWS Config under a normalized schema
(`aws_securityhub_account.main`, `aws_securityhub_standards_subscription.nist_800_53`,
`aws_securityhub_standards_subscription.cis_aws`). This architecture provides a single-pane
view of security posture aligned with the EO's requirement for centralized cybersecurity data
access.

### 3(d) — Multi-Factor Authentication and Encryption

**EO Requirement:** Agencies shall implement multi-factor authentication and encryption for data
at rest and in transit to the maximum extent consistent with Federal records laws and other
applicable laws.

**Project Implementation:**

*Multi-factor authentication:* MFA for root account access is documented as a mandatory operational
requirement in `docs/architecture/03-iam-model.md`. The permissions boundary enforces that human
users cannot bypass MFA requirements by preventing long-term access key creation. Machine identity
uses OIDC federation (inherently multi-factor: the OIDC token requires a valid GitHub Actions
workflow identity plus the IAM trust policy conditions).

*Encryption at rest:* AES-256/KMS encryption is enforced on all storage layers. S3 uses SSE-KMS
with project CMKs and the `DenyNonKMSUploads` bucket policy prevents any unencrypted write
(`modules/s3_secure/main.tf`). EBS volumes use CMK encryption (`modules/ec2_asg/main.tf`).
CloudWatch Logs and SNS use CMK encryption (`modules/logging_monitoring/main.tf`). All CMKs
have automatic annual rotation (`enable_key_rotation = true`, `modules/kms/main.tf`).

*Encryption in transit:* TLS 1.2+ is enforced at the ALB (`ELBSecurityPolicy-TLS13-1-2-2021-06`,
`modules/ec2_asg/main.tf`). HTTP to HTTPS redirect eliminates cleartext entry points. S3
`DenyNonTLS` bucket policies block non-HTTPS API calls. AWS API calls from private instances
travel over VPC endpoints over the AWS backbone.

---

## Section 4 — Enhancing Software Supply Chain Security

Section 4 of EO 14028 requires enhanced security for software used by the federal government,
including the use of automated tools to check for known vulnerabilities, maintaining provenance
of code, and verifying the integrity of open-source software used in production.

### 4(e) — Employing Automated Tools to Verify Security

**EO Requirement:** The Director of NIST shall publish guidelines recommending minimum standards
for vendors' testing of their software source code, including identifying and addressing
vulnerabilities. Software producers shall employ automated tools or comparable processes to
maintain trusted source code supply chains.

**Project Implementation:**

This project implements a fully automated multi-scanner security verification pipeline that
exceeds the minimum standards described in the NIST guidelines published pursuant to EO 14028.

*Static Application Security Testing (SAST) for IaC:* Checkov scans all Terraform configurations
against hundreds of security policy checks on every pull request and push to `main`
(`.github/workflows/security-scan.yml` — `checkov` job). Results are uploaded as SARIF to GitHub
Advanced Security for triaging in the security tab. `soft_fail: false` ensures that any finding
blocks the merge.

*Infrastructure Security Scanning:* tfsec performs Terraform-specific security analysis
(`.github/workflows/security-scan.yml` — `tfsec` job) with SARIF output uploaded to GitHub
Advanced Security. This provides a second independent scanner with different rule sets to reduce
false-negative risk.

*Container/Configuration Vulnerability Scanning:* Trivy scans the repository's configuration
files for HIGH and CRITICAL severity issues (`scan-type: config`, `severity: HIGH,CRITICAL`,
`exit-code: 1`). Trivy's vulnerability database is updated on every CI run, ensuring current CVE
coverage (`.github/workflows/security-scan.yml` — `trivy` job).

*Secret Detection:* Gitleaks scans the full git history (`fetch-depth: 0`) for committed secrets,
credentials, and API keys on every CI run, providing supply chain integrity assurance against
accidental credential exposure (`.github/workflows/security-scan.yml` — `gitleaks` job).

*Pre-commit Enforcement:* The identical suite of tools (Checkov, tfsec, Gitleaks, `terraform fmt`,
`terraform validate`) runs as pre-commit hooks (`.pre-commit-config.yaml`) before any commit can
be created locally, implementing shift-left security and catching vulnerabilities before they enter
the repository at all.

*TFLint:* TFLint checks Terraform code for provider-specific best practices and potential bugs
beyond what `terraform validate` catches (`.github/workflows/terraform-ci.yml` — `lint` job;
`.pre-commit-config.yaml` — `terraform_tflint`).

### 4(g) — Software Bill of Materials (SBOM)

**EO Requirement:** The government shall require software producers to provide a Software Bill of
Materials for each product directly or by publishing it on a public website.

**Project Implementation:**

All infrastructure dependencies are declared with explicit version constraints in `versions.tf`
files across the root module and each submodule, providing a complete bill of materials for all
Terraform providers and modules. `CHANGELOG.md` maintains a versioned history of all
infrastructure changes. Dependabot is configured (`.github/dependabot.yml`) to automatically
open pull requests when GitHub Actions workflow dependencies (including the security scanner
action versions) have updates, providing automated dependency tracking and update notification
that aligns with SBOM maintenance requirements. All action pins in the CI workflows reference
specific versions (e.g., `actions/checkout@v4`, `bridgecrewio/checkov-action@v12`) to provide
reproducible and auditable build provenance.

### 4(h) — Secure Software Development Environment

**EO Requirement:** Agencies shall take steps to ensure that critical software is tested by the
developer using threat modeling; automated testing for vulnerabilities, including penetration
testing; and code reviews by independent experts, where practicable.

**Project Implementation:**

*Threat Modeling:* A complete STRIDE-based threat model is documented at
`docs/architecture/06-threat-model-stride.md`, covering spoofing, tampering, repudiation,
information disclosure, denial of service, and elevation-of-privilege threats for each component.

*Automated Vulnerability Testing:* The four-scanner CI pipeline (Checkov, tfsec, Trivy, Gitleaks)
provides automated vulnerability testing on every code change. Scanner results are stored as SARIF
artifacts in GitHub Advanced Security, enabling tracking of finding history over time.

*Code Review:* The pull request template (`.github/PULL_REQUEST_TEMPLATE.md`) enforces a security
review checklist. CI gates require format, validation, lint, and security scan passage before any
PR can be merged to `main`.

*Architecture Documentation:* Architectural Decision Records (`docs/adr/`) document security-critical
design decisions with explicit rationale, ensuring that architectural choices are traceable and
reviewable by independent experts.

---

## Section 7 — Improving Detection of Cybersecurity Vulnerabilities and Incidents

Section 7 of EO 14028 requires the deployment of Endpoint Detection and Response (EDR) tools,
centralized log management, and improved information sharing to enable rapid detection and response
to cybersecurity incidents on federal networks.

### 7(b) — Endpoint Detection and Response

**EO Requirement:** Agencies shall deploy an Endpoint Detection and Response (EDR) initiative to
support proactive detection of cybersecurity incidents within Federal Government infrastructure,
active cyber hunting, containment and remediation, and incident response.

**Project Implementation:**

AWS GuardDuty (`aws_guardduty_detector.main`, `modules/logging_monitoring/main.tf`) serves as the
cloud-native EDR equivalent, providing continuous ML-based threat detection across CloudTrail
management events, VPC Flow Logs, DNS query logs, and S3 data events (`s3_logs { enable = true }`).
GuardDuty detects threat patterns including: credential exfiltration and lateral movement, anomalous
API call patterns, known malicious IP communication, DNS-based command-and-control, cryptocurrency
mining activity, and S3 exfiltration attempts.

GuardDuty findings are ingested by Security Hub (`aws_securityhub_account.main`) for centralized
aggregation and correlation. The SNS security-alerts topic enables near-real-time notification to
security operations personnel when findings are generated. CloudWatch alarms provide independent
alerting for specific event patterns (unauthorized API calls, root account usage, IAM policy
changes) with 5-minute evaluation periods.

The combination of GuardDuty (behavioral analytics) and CloudWatch metric filters (rule-based
detection) provides layered detection coverage analogous to the EDR capability required by
Section 7(b).

### 7(c) — Logs Retention and Management

**EO Requirement:** Agencies shall establish requirements for logging, log retention, and log
management, with a focus on ensuring centralized access and visibility for the highest level
security operations center of each agency.

**Project Implementation:**

Log retention and management is implemented with explicit retention periods across all log sources.

*CloudTrail:* Multi-region trail (`aws_cloudtrail.main`) delivers logs to an encrypted S3 bucket
(lifecycle policies retain to GLACIER at 90 days, noncurrent versions expire at 365 days) and
streams to a CloudWatch Logs group with 365-day retention (`aws_cloudwatch_log_group.cloudtrail`,
`retention_in_days = 365`). Log-file integrity validation (`enable_log_file_validation = true`)
ensures logs cannot be tampered with undetected.

*VPC Flow Logs:* `aws_flow_log.this` captures all network flows to a CloudWatch Logs group with
365-day retention (`aws_cloudwatch_log_group.flow_logs`, `retention_in_days = 365`,
`modules/vpc/main.tf`).

*S3 Access Logs:* Server access logs for all application buckets are delivered to the designated
log bucket, subject to the same lifecycle policies (STANDARD_IA at 30 days, GLACIER at 90 days,
365-day version history, `modules/s3_secure/main.tf`).

*Centralized Access:* Security Hub provides the centralized security operations view, aggregating
findings from GuardDuty, IAM Access Analyzer, and AWS Config. CloudWatch Logs Insights enables
ad-hoc forensic queries across all log streams. All logs are encrypted with project-managed KMS
CMKs, and the log bucket policies include `DenyNonTLS` to ensure log access is always encrypted
in transit.

*Log Integrity:* CloudTrail digest files (generated every hour by `enable_log_file_validation`)
provide cryptographic proof of log integrity. S3 versioning preserves all versions of log objects,
preventing silent deletion or overwrite. The `DenyNonKMSUploads` policy ensures all log objects
are stored encrypted.

### 7(d) — Cybersecurity Incident Response Information Sharing

**EO Requirement:** Agencies shall remove all barriers to sharing threat information and ensure
that IT service providers share data with federal agencies and the Cybersecurity and Infrastructure
Security Agency (CISA).

**Project Implementation:**

The project's Security Hub configuration (`aws_securityhub_account.main`) provides the technical
foundation for threat-information sharing by standardizing findings in the AWS Security Finding
Format (ASFF), which is compatible with CISA's Cyber Quality Management Framework and can be
integrated with CISA's Automated Indicator Sharing (AIS) program.

GuardDuty findings are normalized within Security Hub and can be forwarded to external SIEM
platforms or CISA sharing endpoints via CloudWatch Events rules and AWS EventBridge — the SNS
topic (`aws_sns_topic.security_alerts`) and CloudWatch alarm architecture provide the integration
points for such external notification without requiring changes to the core infrastructure.

The SECURITY.md file documents the vulnerability disclosure policy, providing a clear channel for
external security researchers to report findings, consistent with EO 14028's information-sharing
objectives. CloudTrail provides a complete, tamper-evident audit trail that can be shared with
CISA or law enforcement during incident investigations. All logs are retained for 365 days to
satisfy the log retention minimums established in CISA guidance issued pursuant to EO 14028.

The open-source nature of this project (Apache 2.0 license) itself advances the EO's information
sharing goals: any organization — federal agency, critical infrastructure operator, or private
enterprise — can adopt, adapt, and improve these security patterns, multiplying the cybersecurity
benefit beyond any single deployment.

---

## Summary Table

| EO 14028 Section | Mandate | Implementation | Key Files |
|---|---|---|---|
| 3(b)(i) | Zero Trust Architecture | IAM roles, OIDC federation, micro-segmentation, least-privilege policies | `modules/iam/main.tf`, `modules/vpc/main.tf`, `modules/security_groups/main.tf` |
| 3(b)(ii) | Centralized cybersecurity data | CloudTrail + CloudWatch Logs + VPC Flow Logs + Security Hub | `modules/logging_monitoring/main.tf`, `modules/vpc/main.tf` |
| 3(d) | MFA and encryption | OIDC MFA-equivalent, KMS at rest, TLS in transit, IMDSv2 | `modules/kms/main.tf`, `modules/s3_secure/main.tf`, `modules/ec2_asg/main.tf` |
| 4(e) | Automated vulnerability testing | Checkov, tfsec, Trivy, Gitleaks in CI and pre-commit | `.github/workflows/security-scan.yml`, `.pre-commit-config.yaml` |
| 4(g) | Software Bill of Materials | `versions.tf` constraints, Dependabot, pinned action versions | `versions.tf`, `.github/dependabot.yml` |
| 4(h) | Secure development environment | STRIDE threat model, PR review gates, SARIF findings | `docs/architecture/06-threat-model-stride.md`, `.github/workflows/terraform-ci.yml` |
| 7(b) | Endpoint Detection and Response | GuardDuty (ML-based), CloudWatch alarms (rule-based), Security Hub | `modules/logging_monitoring/main.tf` |
| 7(c) | Log retention and management | 365-day CloudTrail, Flow Logs, S3 access logs; KMS-encrypted; integrity validation | `modules/logging_monitoring/main.tf`, `modules/vpc/main.tf`, `modules/s3_secure/main.tf` |
| 7(d) | Incident information sharing | Security Hub ASFF, SNS integration points, open-source disclosure | `modules/logging_monitoring/main.tf`, `SECURITY.md` |
