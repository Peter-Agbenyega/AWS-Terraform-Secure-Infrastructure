# Contributing

Thank you for your interest in contributing to this project.

## Branch Model

- `main` is the production branch. All changes reach `main` through pull requests.
- Create feature branches from `main` using the pattern `feat/<short-description>`, `fix/<short-description>`, or `docs/<short-description>`.

## Commit Messages

This project follows [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>(<scope>): <description>

[optional body]
```

Common types: `feat`, `fix`, `docs`, `ci`, `chore`, `refactor`, `test`.

## Pre-commit Hooks

Install [pre-commit](https://pre-commit.com/) and run:

```bash
pre-commit install
```

The following hooks run automatically on every commit:

- `terraform_fmt` — canonical formatting
- `terraform_validate` — syntax and provider validation
- `terraform_tflint` — linting with the AWS ruleset
- `checkov` — static analysis for misconfigurations
- `tfsec` — security-focused static analysis
- `gitleaks` — secret detection
- `markdownlint` — documentation consistency
- `end-of-file-fixer` and `trailing-whitespace` — hygiene

## Pull Request Process

1. Ensure all pre-commit hooks pass locally.
2. Open a pull request against `main` with a clear title and description.
3. All CI checks (terraform-ci, security-scan, docs-lint) must pass.
4. At least one maintainer review is required before merge.

## Security Scanning Gates

Pull requests that introduce HIGH or CRITICAL findings from Checkov or tfsec will not be merged until the findings are resolved or documented as accepted risks in `compliance/scan-methodology.md`.

## Reporting Security Issues

See [SECURITY.md](SECURITY.md) for the vulnerability disclosure process. Do not open public issues for security reports.

## License

By contributing, you agree that your contributions will be licensed under the Apache License 2.0.
