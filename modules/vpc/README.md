# Module: vpc

Creates a hardened, production-ready VPC with public and private subnets, NAT Gateways, VPC Flow Logs, and VPC Endpoints for AWS Systems Manager and S3.

## Features

- VPC with DNS support and DNS hostnames enabled
- Public subnets (one per AZ) with `map_public_ip_on_launch = false`
- Private subnets (one per AZ)
- Internet Gateway attached to the VPC
- NAT Gateway(s) with Elastic IPs – one per AZ by default, or a single shared gateway when `single_nat_gateway = true`
- Separate public and private route tables with correct default routes
- VPC Flow Logs shipped to a CloudWatch Log Group (365-day retention, KMS-encrypted)
- VPC Gateway Endpoint for S3 (routes added to all private route tables)
- VPC Interface Endpoints for SSM, EC2Messages, and SSMMessages (enables Session Manager without internet access)
- Default security group locked down (no ingress or egress rules)
- Consistent `Name`, `Project`, and `Environment` tags on every resource

## Usage

```hcl
module "vpc" {
  source = "./modules/vpc"

  project_name         = "my-project"
  environment          = "prod"
  vpc_cidr             = "10.0.0.0/16"
  availability_zones   = ["us-east-1a", "us-east-1b", "us-east-1c"]
  public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
  single_nat_gateway   = false
  kms_key_arn_cloudwatch = "arn:aws:kms:us-east-1:123456789012:key/mrk-xxxxxxxx"
}
```

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.6.0 |
| aws | >= 5.40.0 |

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `project_name` | `string` | — | Project name prefix for resource names |
| `environment` | `string` | — | Deployment environment (dev / staging / prod) |
| `vpc_cidr` | `string` | — | IPv4 CIDR block for the VPC |
| `public_subnet_cidrs` | `list(string)` | — | CIDR blocks for public subnets (one per AZ) |
| `private_subnet_cidrs` | `list(string)` | — | CIDR blocks for private subnets (one per AZ) |
| `availability_zones` | `list(string)` | — | Availability zones to deploy subnets into |
| `single_nat_gateway` | `bool` | `false` | Use a single shared NAT Gateway instead of one per AZ |
| `kms_key_arn_cloudwatch` | `string` | — | KMS key ARN for CloudWatch Flow Log encryption |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | ID of the VPC |
| `vpc_cidr_block` | Primary CIDR block of the VPC |
| `public_subnet_ids` | List of public subnet IDs |
| `private_subnet_ids` | List of private subnet IDs |
| `nat_gateway_ids` | List of NAT Gateway IDs |
| `flow_log_group_name` | Name of the CloudWatch Log Group for flow logs |
| `s3_endpoint_id` | ID of the S3 Gateway Endpoint |
| `ssm_endpoint_ids` | Map of interface endpoint IDs (ssm, ec2messages, ssmmessages) |
