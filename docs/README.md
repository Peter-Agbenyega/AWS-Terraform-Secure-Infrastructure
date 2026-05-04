# Documentation Index

This directory contains all operational, architectural, and compliance documentation for the AWS Terraform Secure Infrastructure project.

---

## Subdirectories

| Directory | Description |
|-----------|-------------|
| [architecture/](architecture/) | High-level architecture diagrams and design documents |
| [adr/](adr/) | Architecture Decision Records (ADRs) — rationale for key design choices |
| [compliance/](compliance/) | Compliance mapping documents (NIST, CIS, SOC 2) |

---

## Documents

### Operations

| Document | Description |
|----------|-------------|
| [runbook.md](runbook.md) | Operational runbook: alarm response, rollback procedures, GuardDuty investigation |
| [deployment-guide.md](deployment-guide.md) | Step-by-step guide to deploying this infrastructure from scratch |
| [cost-analysis.md](cost-analysis.md) | Monthly cost breakdown and cost optimization recommendations |

---

## Architecture Documents

| Document | Description |
|----------|-------------|
| [architecture/01-high-level-architecture.md](architecture/01-high-level-architecture.md) | High-level architecture overview |
| [architecture/02-network-topology.md](architecture/02-network-topology.md) | VPC and network topology design |
| [architecture/03-iam-model.md](architecture/03-iam-model.md) | IAM roles, policies, and permission model |
| [architecture/04-data-flow.md](architecture/04-data-flow.md) | Data flow diagrams |
| [architecture/06-threat-model-stride.md](architecture/06-threat-model-stride.md) | STRIDE threat model |

---

## Architecture Decision Records

| ADR | Title |
|-----|-------|
| [adr/0001-use-terraform-for-iac.md](adr/0001-use-terraform-for-iac.md) | Use Terraform for Infrastructure-as-Code |
| [adr/0002-multi-az-public-private-subnet-design.md](adr/0002-multi-az-public-private-subnet-design.md) | Multi-AZ Public/Private Subnet Design |
| [adr/0003-iam-least-privilege-with-instance-profiles.md](adr/0003-iam-least-privilege-with-instance-profiles.md) | IAM Least Privilege with Instance Profiles |
| [adr/0004-customer-managed-kms-keys-for-all-encryption.md](adr/0004-customer-managed-kms-keys-for-all-encryption.md) | Customer-Managed KMS Keys for All Encryption |

---

## Quick Links

- [Deployment Guide](deployment-guide.md) — start here for a new deployment
- [Runbook](runbook.md) — start here when responding to an incident
- [Cost Analysis](cost-analysis.md) — start here for budget planning
- [Root README](../README.md) — project overview
