# ADR 0001: Use Terraform for Infrastructure as Code

## Status

Accepted

## Context

The project requires a reproducible, auditable, and version-controlled approach to provisioning AWS infrastructure. Without Infrastructure as Code (IaC), environments drift over time, manual changes go unrecorded, and reproducing a known-good state becomes increasingly difficult. The team evaluated four candidate tools:

- **Terraform (HashiCorp)**: Declarative HCL, multi-cloud provider support, large open-source ecosystem, remote state management, mature module registry.
- **AWS CloudFormation**: Native AWS service, no extra tooling required, but JSON/YAML verbosity and AWS-only scope limit reusability.
- **Pulumi**: General-purpose languages (Python, TypeScript) allow complex logic, but introduces runtime dependencies and a steeper learning curve for infrastructure-focused engineers.
- **AWS CDK**: Generates CloudFormation under the hood; familiar for developers but abstracts away resource-level details that security and operations teams need to audit.

Key requirements driving the decision:

1. All resource changes must be reviewable via pull request before applying.
2. State must be stored centrally and locked to prevent concurrent modifications.
3. Modules must be reusable across environments (dev, staging, prod) with minimal duplication.
4. The toolchain must support multi-cloud expansion if needed in the future.

## Decision

We will use **Terraform** (>= 1.6) as the sole IaC tool for this project. Infrastructure is organized into reusable child modules under `modules/` (e.g., `modules/vpc`, `modules/iam`, `modules/kms`) and composed by environment-specific root configurations under `environments/`. Remote state is stored in an S3 bucket with DynamoDB locking, configured via the `terraform { backend "s3" {} }` block in each root module. The `required_providers` block pins AWS provider versions to prevent unintended upgrades.

## Consequences

**Positive:**
- Every infrastructure change is expressed as a diff in HCL, making peer review and audit straightforward.
- Terraform plan output in CI provides a dry-run gate before any `apply` reaches production.
- Module reuse across environments reduces configuration drift.
- HCL is readable by engineers without a software development background.

**Negative / Trade-offs:**
- A properly secured S3 + DynamoDB state backend must be bootstrapped before any other resources can be managed (chicken-and-egg problem handled by a dedicated `bootstrap/` configuration).
- The team must manage provider version constraints and periodically upgrade them to receive security patches.
- Complex conditional logic in HCL can become difficult to maintain; team discipline around module boundaries is required.
- Engineers unfamiliar with Terraform must complete onboarding before contributing safely.
