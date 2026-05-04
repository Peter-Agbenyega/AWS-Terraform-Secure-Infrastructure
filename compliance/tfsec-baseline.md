# tfsec Baseline Scan Results

## Scan Information

- **Tool**: tfsec v1.28.14
- **Date**: 2026-05-04
- **Command**: `tfsec . --format json`
- **Scope**: All Terraform files in root and modules/

## Summary

| Metric | Count |
|--------|-------|
| Passed | 80 |
| Critical | 0 |
| High | 0 |
| Medium | 0 |
| Low | 0 |
| **Total Issues** | **0** |

## Suppressed Findings (with justification)

The following findings were suppressed with inline `#tfsec:ignore` comments and documented justifications:

| Check ID | Severity | Resource | Justification |
|----------|----------|----------|---------------|
| aws-elb-alb-not-public | HIGH | `module.ec2_asg.aws_lb.app` | ALB is intentionally public-facing to serve web traffic; protected by WAFv2 Web ACL with managed rule sets and HTTPS-only listeners with TLS 1.2+ |
| aws-iam-no-policy-wildcards | HIGH | `module.iam.aws_iam_policy_document.human_user_boundary` | Permissions boundary requires `Allow *` to function as a ceiling; specific `Deny` statements restrict targeted dangerous actions (CreateAccessKey, CreateUser) |
| aws-iam-no-policy-wildcards | HIGH | `module.logging_monitoring.aws_iam_role_policy.cloudtrail_cw_logs` | CloudTrail requires `log-group-arn:*` suffix to write log streams; this is the AWS-recommended IAM pattern for CloudWatch Logs integration |
| aws-iam-no-policy-wildcards | HIGH | `module.vpc.aws_iam_role_policy.flow_logs` | VPC Flow Logs service requires log-group-arn:* suffix; scoped to the specific flow logs CloudWatch Log Group |
| aws-s3-enable-bucket-logging | MEDIUM | `module.s3_secure.aws_s3_bucket.this["logs"]` | The log-destination bucket cannot log to itself (circular reference); all other buckets log to this dedicated logs bucket |

## Conclusion

All findings are either resolved or justified with documented risk acceptance. The project meets the acceptance bar of zero CRITICAL and zero HIGH findings without documented justification.
