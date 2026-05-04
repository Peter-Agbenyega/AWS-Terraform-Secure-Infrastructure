# ADR 0006: CI/CD Shift-Left Security Scanning

## Status

Accepted

## Context

Security findings discovered during or after deployment are significantly more expensive to remediate than those caught during development. A misconfigured S3 bucket policy merged to main and applied to production may require incident response, data exposure investigation, and a hotfix deployment — all under pressure. The same finding caught at pull request time requires only a code change and a re-review.

The team evaluated where in the software development lifecycle security controls should be enforced:

- **Post-deployment scanning only**: Detects issues in running infrastructure but too late to prevent them from reaching production. Suitable as a defense-in-depth layer but not a primary gate.
- **Pre-commit hooks only**: Fast feedback but easily bypassed locally; not enforceable across all contributors.
- **CI pipeline gates (shift-left)**: Enforced on every pull request before merge, cannot be bypassed without explicit suppression, and produces auditable records of findings and suppressions.
- **Manual security review**: High signal but does not scale with velocity; should complement, not replace, automated scanning.

Tools evaluated for the CI pipeline:

- **Checkov**: Static analysis of Terraform HCL and other IaC formats against CIS, NIST, and HIPAA benchmarks. Outputs SARIF.
- **tfsec** (now Trivy IaC): Fast Terraform-specific security linter with AWS-specific checks. Outputs SARIF.
- **Gitleaks**: Detects hard-coded secrets (API keys, credentials) in git history and staged changes.
- **Trivy**: Container image and filesystem vulnerability scanner; used for dependency and container scanning in addition to IaC.

## Decision

Security scanning is integrated into the CI/CD pipeline via `.github/workflows/security-scan.yml` with the following enforcement rules:

1. **Checkov** scans all `*.tf` files on every pull request targeting `main`. Findings of severity `HIGH` or `CRITICAL` fail the build. Accepted suppressions are documented inline with `#checkov:skip` comments that include a justification string.

2. **tfsec / Trivy IaC** runs in parallel with Checkov, scanning the same Terraform source. Results are uploaded to GitHub Code Scanning via SARIF (`github/codeql-action/upload-sarif`) so findings appear inline on pull request diffs.

3. **Gitleaks** scans the full git history on every push and pull request. Any detected secret pattern immediately fails the workflow. Baseline suppression is managed via `.gitleaks.toml`.

4. **Trivy** scans container images (if present) and `requirements.txt` / `package.json` manifests for known CVEs. `HIGH` and `CRITICAL` CVEs with a fix available fail the build.

5. All SARIF results are retained as GitHub Actions artifacts for 30 days and uploaded to GitHub Advanced Security Code Scanning, providing a unified dashboard of IaC and dependency findings.

## Consequences

**Positive:**
- Security defects in Terraform code are caught before they reach any AWS environment, dramatically reducing remediation cost.
- SARIF uploads provide inline PR annotations, making it easy for authors to understand and fix findings without leaving the GitHub interface.
- Gitleaks prevents credentials from entering version control history, where they would persist even after deletion from the working tree.
- The unified Code Scanning dashboard gives security teams visibility across all repositories without separate tooling.

**Negative / Trade-offs:**
- Each security scan job adds approximately 2-3 minutes to the total CI pipeline duration. Teams accustomed to sub-minute pipelines will notice the increase.
- False positives from Checkov and tfsec are inevitable, particularly for intentional deviations from defaults (e.g., a public S3 bucket for static website hosting). Each suppression requires a documented justification, adding a small administrative overhead.
- Maintaining scanner version pins in the workflow file requires periodic updates to stay current with new rules; stale scanners may miss newly published checks.
- Gitleaks pattern updates may flag previously undetected historical commits, requiring retroactive remediation or suppression baseline updates.
