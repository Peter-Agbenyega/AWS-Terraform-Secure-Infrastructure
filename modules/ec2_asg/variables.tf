variable "project_name" {
  description = "Name of the project, used for resource naming and tagging."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC in which resources will be created."
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the Auto Scaling Group instances."
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for the Application Load Balancer."
  type        = list(string)
}

variable "instance_type" {
  description = "EC2 instance type for the Launch Template."
  type        = string
  default     = "t3.small"
}

variable "min_size" {
  description = "Minimum number of instances in the Auto Scaling Group."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of instances in the Auto Scaling Group."
  type        = number
  default     = 6
}

variable "desired_capacity" {
  description = "Desired number of instances in the Auto Scaling Group."
  type        = number
  default     = 2
}

variable "instance_profile_name" {
  description = "Name of the IAM instance profile to attach to EC2 instances."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group ID to attach to the Application Load Balancer."
  type        = string
}

variable "app_security_group_id" {
  description = "Security group ID to attach to the EC2 application instances."
  type        = string
}

variable "kms_key_arn_ebs" {
  description = "ARN of the KMS key used to encrypt EBS root volumes."
  type        = string
}

variable "log_bucket_name" {
  description = "Name of the S3 bucket used for ALB access logs."
  type        = string
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS listener. Leave empty to use a fixed-response instead."
  type        = string
  default     = ""
}
