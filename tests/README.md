# Tests

This directory contains validation and testing scripts for the AWS Terraform Secure Infrastructure project.

---

## Contents

| File | Description |
|------|-------------|
| [`validate.sh`](validate.sh) | Runs Terraform format checks and validation across the root module and all child modules |

---

## Running the Tests

All scripts are intended to be run from the repository root.

```bash
# Make scripts executable (first time only)
chmod +x tests/validate.sh

# Run format and validation checks
./tests/validate.sh
```

A zero exit code indicates all checks passed. A non-zero exit code indicates at least one check failed; the failing step will be printed to stderr.

---

## What validate.sh Checks

1. **`terraform fmt -check -recursive`** — Verifies all `.tf` files are formatted according to Terraform's canonical style. Run `terraform fmt -recursive` to auto-fix formatting issues.
2. **`terraform init -backend=false`** — Initializes the root module without connecting to the remote backend, downloading required providers locally for validation.
3. **`terraform validate`** — Validates the root module configuration for syntax correctness and internal consistency.
4. **Per-module validation** — Repeats `terraform init -backend=false` and `terraform validate` inside each directory under `modules/`.

---

## CI Integration

These checks run automatically in the GitHub Actions CI pipeline on every pull request. See `.github/workflows/` for the workflow definitions.

To replicate the CI checks locally before pushing:

```bash
./tests/validate.sh
```

---

## Adding New Tests

For more advanced testing (e.g., infrastructure unit tests or integration tests), consider:

- [Terratest](https://terratest.gruntwork.io/) — Go-based integration testing framework for Terraform
- [terraform-compliance](https://terraform-compliance.com/) — BDD-style compliance testing
- [conftest](https://www.conftest.dev/) — Policy testing using Open Policy Agent (OPA) with Rego policies
