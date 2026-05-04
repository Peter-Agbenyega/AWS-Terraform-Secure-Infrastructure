# security_groups

Terraform module that provisions a layered set of AWS Security Groups for a secure, least-privilege network architecture.

## Security Groups Created

| Resource | Purpose |
|---|---|
| **ALB SG** | Accepts public HTTP (80) and HTTPS (443) traffic. Egress is locked to the App SG on port 443 only. |
| **App Instance SG** | Accepts HTTPS only from the ALB SG. Egress allows HTTPS to the internet for OS updates and AWS public API calls. All other traffic is implicitly denied. |
| **VPC Endpoint SG** | Accepts HTTPS from the App Instance SG and from the VPC CIDR block, enabling private connectivity to AWS services via Interface Endpoints. |
| **Admin SG** | Accepts SSH (22) from an explicit allow-list of CIDR blocks. `0.0.0.0/0` is rejected by input validation. |

## Usage

```hcl
module "security_groups" {
  source = "./modules/security_groups"

  project_name        = "my-project"
  environment         = "prod"
  vpc_id              = module.vpc.vpc_id
  allowed_admin_cidrs = ["10.0.0.0/8", "192.168.1.0/24"]
}
```

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.6.0 |
| aws | >= 5.40.0 |

## Inputs

| Name | Description | Type | Required |
|---|---|---|---|
| `project_name` | Name of the project, used in resource names and tags. | `string` | yes |
| `environment` | Deployment environment (e.g. dev, staging, prod). | `string` | yes |
| `vpc_id` | ID of the VPC in which to create the security groups. | `string` | yes |
| `allowed_admin_cidrs` | List of CIDR blocks allowed SSH access. `0.0.0.0/0` is rejected. | `list(string)` | yes |

## Outputs

| Name | Description |
|---|---|
| `alb_security_group_id` | ID of the ALB security group. |
| `app_security_group_id` | ID of the app instance security group. |
| `vpc_endpoint_security_group_id` | ID of the VPC endpoint security group. |
| `admin_security_group_id` | ID of the admin security group. |
