variable "project_name" {
  description = "Name of the project. Used as a prefix for resource naming."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "vpc_cidr" {
  description = "The IPv4 CIDR block for the VPC."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "List of CIDR blocks for the public subnets, one per availability zone."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "List of CIDR blocks for the private subnets, one per availability zone."
  type        = list(string)
}

variable "availability_zones" {
  description = "List of availability zones in which to create subnets."
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "If true, provision a single shared NAT Gateway instead of one per AZ. Reduces cost at the expense of resiliency."
  type        = bool
  default     = false
}

variable "kms_key_arn_cloudwatch" {
  description = "ARN of the KMS key used to encrypt the CloudWatch Log Group for VPC Flow Logs."
  type        = string
}
