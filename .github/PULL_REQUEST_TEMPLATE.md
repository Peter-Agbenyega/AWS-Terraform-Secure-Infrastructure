## Summary

Brief description of changes and motivation.

## Type of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Enhancement to existing feature
- [ ] Documentation update
- [ ] CI/CD change
- [ ] Refactoring (no functional change)

## Modules Affected

- [ ] `kms`
- [ ] `vpc`
- [ ] `security_groups`
- [ ] `iam`
- [ ] `s3_secure`
- [ ] `ec2_asg`
- [ ] `logging_monitoring`
- [ ] Root configuration
- [ ] None (docs/CI only)

## Checklist

- [ ] `terraform fmt -recursive` passes
- [ ] `terraform validate` passes for all affected modules
- [ ] Checkov scan: no new HIGH or CRITICAL findings
- [ ] tfsec scan: no new HIGH or CRITICAL findings
- [ ] Documentation updated if applicable
- [ ] Compliance mappings updated if controls changed

## Security Considerations

Describe any security implications of these changes.

## Test Plan

How were these changes tested?
