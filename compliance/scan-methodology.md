# Security Scan Methodology

**Project:** AWS Terraform Secure Infrastructure
**Last Updated:** 2025-05-03
**Maintained By:** Platform / Security Engineering

---

## Table of Contents

1. [Overview](#overview)
2. [Tools](#tools)
3. [Exact Docker Commands](#exact-docker-commands)
4. [Scan Schedule and Triggers](#scan-schedule-and-triggers)
5. [Acceptance Criteria](#acceptance-criteria)
6. [How to Reproduce the Scans](#how-to-reproduce-the-scans)
7. [Interpreting Results](#interpreting-results)
8. [Finding Management and Suppression Policy](#finding-management-and-suppression-policy)
9. [Baseline Maintenance](#baseline-maintenance)

---

## Overview

This document defines the security static analysis methodology used to validate that all Terraform infrastructure code in this repository meets a defined security baseline before deployment. All scans are performed against the Terraform source files (`.tf`), not against deployed AWS resources. Runtime security monitoring is handled separately by GuardDuty, Config, and Security Hub.

---

## Tools

### Checkov

| Attribute | Value |
|-----------|-------|
| Tool | [Checkov](https://www.checkov.io/) by Bridgecrew / Prisma Cloud |
| Docker Image | `bridgecrew/checkov:latest` |
| Pinned Version | `bridgecrew/checkov:3.2.0` (update this field after each intentional image update) |
| Scan Target | Terraform HCL files (framework: `terraform`) |
| Output Format | JSON |
| Output File | `compliance/checkov-baseline.json` |
| Coverage | CIS AWS Benchmarks, NIST 800-53, PCI-DSS, SOC 2, HIPAA, and custom Bridgecrew policies |

Checkov performs static analysis of Terraform resource definitions and checks them against a library of over 1,000 built-in security and compliance policies. It does not require AWS credentials or a deployed environment.

### tfsec

| Attribute | Value |
|-----------|-------|
| Tool | [tfsec](https://aquasecurity.github.io/tfsec/) by Aqua Security |
| Docker Image | `aquasec/tfsec:latest` |
| Pinned Version | `aquasec/tfsec:v1.28.4` (update this field after each intentional image update) |
| Scan Target | Terraform HCL files |
| Output Format | JSON |
| Output File | `compliance/tfsec-baseline.json` |
| Coverage | AWS security best practices, CIS benchmarks, misconfiguration detection |

tfsec is a purpose-built static analysis tool for Terraform that identifies misconfigurations, insecure defaults, and non-compliant resource configurations. Results are complementary to Checkov, as the tools use different rule engines and may catch different issues.

---

## Exact Docker Commands

The following commands are the canonical scan commands. They are executed by `scripts/run-security-scans.sh` and the GitHub Actions CI workflow. Both commands must be run from the **repository root**.

### Checkov

```bash
docker run --rm \
  -v $(pwd):/tf \
  bridgecrew/checkov \
  -d /tf \
  --output json \
  --quiet \
  > compliance/checkov-baseline.json
```

**Flags explained:**

| Flag | Meaning |
|------|---------|
| `--rm` | Remove the container after it exits |
| `-v $(pwd):/tf` | Mount the current directory (repository root) as `/tf` inside the container |
| `-d /tf` | Scan the directory `/tf` (the mounted repository) |
| `--output json` | Write results in machine-readable JSON format |
| `--quiet` | Suppress progress bars; output only results |

To pin to a specific Checkov version (recommended for reproducible CI):

```bash
docker run --rm \
  -v $(pwd):/tf \
  bridgecrew/checkov:3.2.0 \
  -d /tf \
  --output json \
  --quiet \
  > compliance/checkov-baseline.json
```

### tfsec

```bash
docker run --rm \
  -v $(pwd):/src \
  aquasec/tfsec \
  /src \
  --format json \
  > compliance/tfsec-baseline.json
```

**Flags explained:**

| Flag | Meaning |
|------|---------|
| `--rm` | Remove the container after it exits |
| `-v $(pwd):/src` | Mount the current directory as `/src` inside the container |
| `/src` | Directory to scan |
| `--format json` | Write results in JSON format |

To pin to a specific tfsec version:

```bash
docker run --rm \
  -v $(pwd):/src \
  aquasec/tfsec:v1.28.4 \
  /src \
  --format json \
  > compliance/tfsec-baseline.json
```

---

## Scan Schedule and Triggers

| Trigger | Action |
|---------|--------|
| Every pull request to `main` | Both Checkov and tfsec run in CI; PR blocked if CRITICAL/HIGH found |
| Merge to `main` | Scans re-run; baselines are refreshed and stored as CI artifacts |
| Weekly scheduled CI run (Mondays 08:00 UTC) | Scans run against `main` to detect newly published rules that match existing code |
| Before any production deployment | Engineer must run `./scripts/run-security-scans.sh` locally and confirm zero CRITICAL/HIGH |

---

## Acceptance Criteria

The following criteria must be met before code is merged or deployed:

| Severity | Requirement |
|----------|-------------|
| **CRITICAL** | **Zero findings.** No exceptions permitted. All CRITICAL findings must be remediated before merge. |
| **HIGH** | **Zero undocumented findings.** Each HIGH finding must either be remediated or have an inline suppression comment with a written justification **and** a corresponding ADR entry in `docs/adr/`. |
| **MEDIUM** | Must be triaged. May be accepted with documented risk acknowledgement from the engineering lead. |
| **LOW** | Informational. Addressed on a best-effort basis in the next planned sprint. |

A deployment that violates the CRITICAL or HIGH criteria is considered non-compliant and must not proceed to production without explicit written sign-off from the security team lead.

---

## How to Reproduce the Scans

### Option 1: Using the helper script (recommended)

```bash
# From the repository root
./scripts/run-security-scans.sh
```

This script handles Docker image pulls, output directory creation, and error handling automatically.

### Option 2: Running the Docker commands directly

Ensure Docker is running, then from the repository root:

```bash
# Create the output directory if it does not exist
mkdir -p compliance

# Run Checkov
docker run --rm \
  -v $(pwd):/tf \
  bridgecrew/checkov \
  -d /tf \
  --output json \
  --quiet \
  > compliance/checkov-baseline.json

# Run tfsec
docker run --rm \
  -v $(pwd):/src \
  aquasec/tfsec \
  /src \
  --format json \
  > compliance/tfsec-baseline.json
```

### Option 3: Native installation (no Docker)

If Docker is not available, install the tools natively:

```bash
# Checkov (requires Python 3.8+)
pip install checkov
checkov -d . --output json --quiet > compliance/checkov-baseline.json

# tfsec (requires Go or binary download)
# See https://aquasecurity.github.io/tfsec/latest/getting-started/installation/
tfsec . --format json > compliance/tfsec-baseline.json
```

Note: Native installations may produce slightly different results from Docker-based scans due to version differences. Docker-based scans are the canonical method for CI and audit purposes.

### Viewing the Summary Report

After generating baselines:

```bash
./scripts/generate-compliance-report.sh
```

---

## Interpreting Results

### Checkov JSON Structure

```json
{
  "summary": {
    "passed": 120,
    "failed": 5,
    "skipped": 2,
    "parsing_error": 0
  },
  "results": {
    "failed_checks": [
      {
        "check_id": "CKV_AWS_18",
        "check.name": "Ensure the S3 bucket has access logging enabled",
        "severity": "MEDIUM",
        "repo_file_path": "modules/s3_secure/main.tf",
        "file_line_range": [12, 20]
      }
    ]
  }
}
```

### tfsec JSON Structure

```json
{
  "results": [
    {
      "rule_id": "aws-s3-enable-bucket-logging",
      "long_id": "aws-s3-enable-bucket-logging",
      "rule_description": "S3 Bucket does not have logging enabled.",
      "severity": "MEDIUM",
      "location": {
        "filename": "modules/s3_secure/main.tf",
        "start_line": 12,
        "end_line": 20
      }
    }
  ]
}
```

---

## Finding Management and Suppression Policy

### When to suppress a finding

Suppress a finding only when:

1. It is a **confirmed false positive** (the tool is flagging a pattern that does not apply to this context).
2. The **compensating control** is implemented elsewhere (e.g., access logging is handled by a centralized module, not the individual resource).
3. The **cost or complexity** of remediation is disproportionate to the risk, and this has been accepted in writing by the security team.

### How to suppress

**Checkov — inline suppression:**

```hcl
resource "aws_s3_bucket" "logs" {
  # checkov:skip=CKV_AWS_18:Access logging is handled by the centralized logging_monitoring module
  bucket = "${var.project_name}-logs"
}
```

**tfsec — inline suppression:**

```hcl
resource "aws_s3_bucket" "logs" {
  bucket = "${var.project_name}-logs" #tfsec:ignore:aws-s3-enable-bucket-logging -- centralized logging in logging_monitoring module
}
```

Every suppression **must** include a human-readable justification after the colon/double-dash. Suppressions without justifications will be rejected in code review.

---

## Baseline Maintenance

- Update the pinned Docker image versions in this document and in the CI workflow whenever a new major version of Checkov or tfsec is released.
- Re-run scans and update the baselines after any significant infrastructure change.
- Review new rule additions in Checkov and tfsec release notes as part of the monthly security review.
- Archive old baselines before overwriting (the CI system retains previous artifacts automatically).
