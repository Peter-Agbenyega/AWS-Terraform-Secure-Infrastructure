# AWS Terraform Secure Infrastructure

A reusable, security-hardened AWS landing zone implementing NIST SP 800-53 Rev. 5 and CIS AWS Foundations Benchmark v3.0.0 controls, designed to lower the cost of cyber-compliance for U.S. small and medium businesses — a population that CISA, NIST, and the National Cybersecurity Strategy explicitly identify as systemically under-protected.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.6.0-7B42BC?logo=terraform)
![AWS Provider](https://img.shields.io/badge/AWS_Provider-%3E%3D5.40.0-FF9900?logo=amazonaws)
![License](https://img.shields.io/badge/License-Apache_2.0-blue)
![CI](https://img.shields.io/badge/CI-Terraform_CI-green)
![Checkov](https://img.shields.io/badge/Checkov-Passing-brightgreen)
![tfsec](https://img.shields.io/badge/tfsec-0_Issues-brightgreen)

## Why This Project Exists

Small and medium businesses represent the vast majority of U.S. enterprises, yet face disproportionate cybersecurity risk. The [National Cybersecurity Strategy (2023)](https://www.whitehouse.gov/wp-content/uploads/2023/03/National-Cybersecurity-Strategy-2023.pdf) and [Executive Order 14028](https://www.whitehouse.gov/briefing-room/presidential-actions/2021/05/12/executive-order-on-improving-the-nations-cybersecurity/) identify the cybersecurity of critical infrastructure and the broader digital ecosystem — including the SMBs that compose it — as a national priority.

This project provides a production-ready, compliance-mapped Terraform module library that enables organizations to deploy a security-hardened AWS environment with embedded compliance controls, reducing the expertise and cost barrier to secure cloud adoption.

## What It Deploys

- **[VPC with Network Isolation](modules/vpc/)** — Multi-AZ public/private subnet architecture with VPC Flow Logs, NAT Gateways, VPC Endpoints (S3, SSM), and locked-down default security group
- **[Security Groups](modules/security_groups/)** — Least-privilege network access controls for ALB, application instances, VPC endpoints, and administrative access with CIDR validation
- **[IAM Least-Privilege Roles](modules/iam/)** — Instance profiles, GitHub Actions OIDC federation, password policy enforcement, IAM Access Analyzer, and permissions boundaries
- **[Customer-Managed KMS Keys](modules/kms/)** — Per-data-domain encryption keys (S3, EBS, CloudWatch Logs, CloudTrail) with automatic rotation and scoped key policies
- **[Hardened S3 Buckets](modules/s3_secure/)** — Public access blocked, SSE-KMS with bucket keys, versioning, lifecycle policies, TLS-only bucket policies, and access logging
- **[EC2 Auto Scaling with ALB and WAF](modules/ec2_asg/)** — IMDSv2-required Launch Template, EBS encryption, HTTPS-only ALB with TLS 1.2+, WAFv2 with AWS Managed Rules, and detailed monitoring
- **[Logging and Monitoring](modules/logging_monitoring/)** — CloudTrail (multi-region, log validation, KMS), AWS Config with NIST conformance pack, GuardDuty, Security Hub, and 11 CloudWatch metric filter alarms

## Architecture

```mermaid
graph TB
    Internet((Internet)) --> WAF[WAFv2 Web ACL]
    WAF --> ALB[Application Load Balancer<br/>Public Subnets]
    ALB --> ASG[Auto Scaling Group<br/>EC2 Instances<br/>Private Subnets]
    ASG --> S3[S3 Buckets<br/>SSE-KMS Encrypted]
    ASG --> KMS[Customer-Managed<br/>KMS Keys]

    subgraph Security & Logging
        CT[CloudTrail]
        CW[AWS Config]
        GD[GuardDuty]
        SH[Security Hub]
    end

    ASG -.-> CT
    S3 -.-> CT
    CT --> SH
    CW --> SH
    GD --> SH
```

For detailed views, see [docs/architecture/](docs/architecture/):
- [High-Level Architecture](docs/architecture/01-high-level-architecture.md)
- [Network Topology](docs/architecture/02-network-topology.md)
- [IAM Model](docs/architecture/03-iam-model.md)
- [Data Flow](docs/architecture/04-data-flow.md)
- [Logging and Monitoring](docs/architecture/05-logging-and-monitoring.md)
- [Threat Model (STRIDE)](docs/architecture/06-threat-model-stride.md)

## Compliance Posture

| Framework | Coverage | Mapping Document |
|-----------|----------|-----------------|
| NIST SP 800-53 Rev. 5 | 24 controls mapped | [nist-800-53-rev5-mapping.md](docs/compliance/nist-800-53-rev5-mapping.md) |
| CIS AWS Foundations Benchmark v3.0.0 | Sections 1-5 mapped | [cis-aws-foundations-benchmark-v3.md](docs/compliance/cis-aws-foundations-benchmark-v3.md) |
| AWS Well-Architected Security Pillar | SEC 1-10 addressed | [aws-well-architected-security-pillar.md](docs/compliance/aws-well-architected-security-pillar.md) |
| Executive Order 14028 | Sections 3, 4, 7 aligned | [eo-14028-alignment.md](docs/compliance/eo-14028-alignment.md) |

## Security Scanning

Every pull request and push to `main` triggers automated security scanning:

| Scanner | Purpose | Severity Gate |
|---------|---------|---------------|
| [Checkov](https://www.checkov.io/) | Infrastructure misconfiguration detection | HIGH/CRITICAL must be resolved or justified |
| [tfsec](https://aquasecurity.github.io/tfsec/) | Terraform-specific security analysis | HIGH/CRITICAL must be resolved or justified |
| [Gitleaks](https://github.com/gitleaks/gitleaks) | Secret detection in code and history | Any finding blocks merge |
| [Trivy](https://trivy.dev/) | Configuration vulnerability scanning | HIGH/CRITICAL findings block merge |

Current baseline results are in [compliance/](compliance/):
- [Checkov Baseline](compliance/checkov-baseline.md) — 468 passed, 38 justified findings
- [tfsec Baseline](compliance/tfsec-baseline.md) — 80 passed, 0 issues (5 suppressed with justification)
- [Scan Methodology](compliance/scan-methodology.md)

## Quick Start

```bash
# Clone the repository
git clone https://github.com/Peter-Agbenyega/AWS-Terraform-Secure-Infrastructure.git
cd AWS-Terraform-Secure-Infrastructure

# Configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Configure remote backend (optional but recommended)
cp backend.tf.example backend.tf
# Edit backend.tf with your S3 bucket and DynamoDB table

# Initialize and deploy
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

For detailed setup instructions, see [docs/deployment-guide.md](docs/deployment-guide.md).

## Repository Structure

```
AWS-Terraform-Secure-Infrastructure/
├── main.tf                          # Root module — orchestrates all child modules
├── variables.tf                     # Top-level input variables with validation
├── outputs.tf                       # Root outputs (VPC, ALB, KMS, IAM, S3)
├── versions.tf                      # Terraform and provider version constraints
├── providers.tf                     # AWS provider with default compliance tags
├── backend.tf.example               # S3 + DynamoDB remote backend template
├── terraform.tfvars.example         # Example variable values
├── LICENSE                          # Apache License 2.0
├── SECURITY.md                      # Vulnerability disclosure policy
├── CONTRIBUTING.md                  # Contribution guidelines
├── CODE_OF_CONDUCT.md               # Contributor Covenant v2.1
├── CHANGELOG.md                     # Release history
├── .gitignore                       # Terraform-specific ignores
├── .pre-commit-config.yaml          # Pre-commit hook configuration
├── .editorconfig                    # Editor formatting standards
│
├── modules/
│   ├── kms/                         # Customer-managed KMS keys with rotation
│   ├── vpc/                         # Multi-AZ VPC with flow logs and endpoints
│   ├── security_groups/             # Least-privilege network access controls
│   ├── iam/                         # Roles, instance profiles, OIDC, password policy
│   ├── s3_secure/                   # Encrypted, versioned, access-logged S3 buckets
│   ├── ec2_asg/                     # ASG, ALB, WAF, IMDSv2, EBS encryption
│   └── logging_monitoring/          # CloudTrail, Config, GuardDuty, Security Hub
���
├── .github/
│   ├── workflows/
│   │   ├── terraform-ci.yml         # Format, validate, lint
│   │   ├── security-scan.yml        # Checkov, tfsec, Gitleaks, Trivy
│   │   └── docs-lint.yml            # Markdown lint and link check
│   ├── ISSUE_TEMPLATE/              # Bug report and feature request templates
│   ├── PULL_REQUEST_TEMPLATE.md     # PR checklist
│   └── dependabot.yml               # Automated dependency updates
│
├── docs/
│   ├── architecture/                # 6 architecture docs with Mermaid diagrams
│   ├── compliance/                  # NIST, CIS, Well-Architected, EO 14028 mappings
│   ├── adr/                         # 7 Architecture Decision Records
│   ├── niw/                         # NIW petition evidence and documentation
│   ├── runbook.md                   # Operational response procedures
│   ├── deployment-guide.md          # Step-by-step deployment instructions
│   └── cost-analysis.md             # Monthly cost estimate and optimization
│
├── compliance/
│   ├─��� checkov-baseline.json        # Raw Checkov scan output
│   ├── checkov-baseline.md          # Human-readable Checkov summary
│   ├── tfsec-baseline.json          # Raw tfsec scan output
│   ├── tfsec-baseline.md            # Human-readable tfsec summary
│   └── scan-methodology.md          # Scan reproduction instructions
│
├── tests/
│   └── validate.sh                  # Terraform format and validation checks
│
└── scripts/
    ├── run-security-scans.sh        # Run Checkov and tfsec locally
    ├── generate-compliance-report.sh # Parse scan baselines
    └── deploy.sh                    # Deployment wrapper script
```

## Documentation Index

| Category | Documents |
|----------|-----------|
| Architecture | [High-Level](docs/architecture/01-high-level-architecture.md), [Network](docs/architecture/02-network-topology.md), [IAM](docs/architecture/03-iam-model.md), [Data Flow](docs/architecture/04-data-flow.md), [Logging](docs/architecture/05-logging-and-monitoring.md) |
| Threat Model | [STRIDE Analysis](docs/architecture/06-threat-model-stride.md) |
| Compliance | [NIST 800-53](docs/compliance/nist-800-53-rev5-mapping.md), [CIS AWS v3](docs/compliance/cis-aws-foundations-benchmark-v3.md), [Well-Architected](docs/compliance/aws-well-architected-security-pillar.md), [EO 14028](docs/compliance/eo-14028-alignment.md) |
| ADRs | [ADR-0001](docs/adr/0001-use-terraform-for-iac.md) through [ADR-0007](docs/adr/0007-cloudtrail-config-guardduty-baseline.md) |
| Operations | [Runbook](docs/runbook.md), [Deployment Guide](docs/deployment-guide.md), [Cost Analysis](docs/cost-analysis.md) |
| NIW Evidence | [National Importance](docs/niw/national-importance-statement.md), [SMB Case](docs/niw/smb-cybersecurity-case.md), [Citations](docs/niw/citations-and-references.md), [Prong Mapping](docs/niw/prong-mapping.md) |

## Threat Model

This project includes a formal [STRIDE threat model](docs/architecture/06-threat-model-stride.md) covering all six STRIDE categories across the architecture's trust boundaries. Each risk category is mapped to implemented mitigations and NIST 800-53 control references, with Terraform resource evidence.

## Project Status and Roadmap

**Current State**: All seven modules are implemented with full compliance mappings, CI/CD pipelines, architecture documentation, and security scanner baselines.

**Roadmap**:
- Add Terratest-based integration tests
- Implement S3 cross-region replication option for disaster recovery
- Add WAF logging to CloudWatch Logs
- Add AWS Organizations support for multi-account deployment
- Implement cost anomaly detection with AWS Cost Explorer
- Add support for EKS module with container security controls

## Author and Context

**Peter Christian Agbenyega**

- AWS Certified Solutions Architect — Associate (SAA-C03)
- AWS Certified Solutions Architect — Professional (SAP-C02)
- AWS Certified Security — Specialty (SCS-C02)
- M.S. in Cloud Computing Systems, University of Maryland Global Campus
- DevSecOps practitioner focused on compliance-driven cloud infrastructure

Contact: peter.cagbenyega@gmail.com

This project demonstrates the design and implementation of a security-hardened AWS landing zone with embedded compliance controls, serving as evidence of technical capability in cloud security architecture and Infrastructure-as-Code.

## License

This project is licensed under the [Apache License 2.0](LICENSE).
