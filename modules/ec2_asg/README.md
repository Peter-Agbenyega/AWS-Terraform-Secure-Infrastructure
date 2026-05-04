# ec2_asg

Terraform module that provisions a production-ready EC2 Auto Scaling Group behind a security-hardened Application Load Balancer, protected by WAFv2.

## Resources created

| Resource | Description |
|---|---|
| `aws_launch_template` | IMDSv2-enforced, KMS-encrypted root volume, detailed monitoring |
| `aws_autoscaling_group` | Multi-AZ across private subnets, ELB health checks |
| `aws_lb` | Internet-facing ALB in public subnets with access logging |
| `aws_lb_target_group` | HTTPS:443 target group with `/health` health checks |
| `aws_lb_listener` (HTTPS) | TLS 1.3/1.2 policy, forwards to target group or returns 503 when no cert is provided |
| `aws_lb_listener` (HTTP) | Permanent (301) redirect to HTTPS |
| `aws_wafv2_web_acl` | AWS Managed Rules + IP reputation list + rate limiting (2 000 req/5 min) |
| `aws_wafv2_web_acl_association` | Attaches the WAF ACL to the ALB |

## Usage

```hcl
module "ec2_asg" {
  source = "./modules/ec2_asg"

  project_name          = "myapp"
  environment           = "prod"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  public_subnet_ids     = module.vpc.public_subnet_ids
  instance_type         = "t3.small"
  min_size              = 2
  max_size              = 6
  desired_capacity      = 2
  instance_profile_name = module.iam.instance_profile_name
  alb_security_group_id = module.security_groups.alb_sg_id
  app_security_group_id = module.security_groups.app_sg_id
  kms_key_arn_ebs       = module.kms.ebs_key_arn
  log_bucket_name       = module.s3.log_bucket_name
  certificate_arn       = "arn:aws:acm:us-east-1:123456789012:certificate/abc-123"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `project_name` | Project name used for naming and tagging | `string` | — | yes |
| `environment` | Deployment environment (dev / staging / prod) | `string` | — | yes |
| `vpc_id` | VPC ID | `string` | — | yes |
| `private_subnet_ids` | Private subnet IDs for ASG instances | `list(string)` | — | yes |
| `public_subnet_ids` | Public subnet IDs for the ALB | `list(string)` | — | yes |
| `instance_type` | EC2 instance type | `string` | `"t3.small"` | no |
| `min_size` | ASG minimum instance count | `number` | `2` | no |
| `max_size` | ASG maximum instance count | `number` | `6` | no |
| `desired_capacity` | ASG desired instance count | `number` | `2` | no |
| `instance_profile_name` | IAM instance profile name | `string` | — | yes |
| `alb_security_group_id` | Security group ID for the ALB | `string` | — | yes |
| `app_security_group_id` | Security group ID for EC2 instances | `string` | — | yes |
| `kms_key_arn_ebs` | KMS key ARN for EBS encryption | `string` | — | yes |
| `log_bucket_name` | S3 bucket name for ALB access logs | `string` | — | yes |
| `certificate_arn` | ACM certificate ARN for HTTPS listener | `string` | `""` | no |

## Outputs

| Name | Description |
|---|---|
| `alb_dns_name` | DNS name of the ALB |
| `alb_arn` | ARN of the ALB |
| `target_group_arn` | ARN of the target group |
| `launch_template_id` | ID of the launch template |
| `asg_name` | Name of the Auto Scaling Group |
| `waf_web_acl_arn` | ARN of the WAFv2 Web ACL |

## Security highlights

- **IMDSv2** enforced on all instances (prevents SSRF-based metadata attacks).
- **EBS encryption** with a customer-managed KMS key.
- **SSH password authentication** disabled via user data.
- **Automatic security updates** via `dnf-automatic` on Amazon Linux 2023.
- **ALB** drops requests with invalid HTTP headers.
- **TLS 1.2+** enforced via `ELBSecurityPolicy-TLS13-1-2-2021-06`.
- **WAFv2** blocks known bad inputs, IP reputation threats, and rate-limit abusers.

## Requirements

| Name | Version |
|---|---|
| Terraform | >= 1.6.0 |
| AWS provider | >= 5.40.0 |
