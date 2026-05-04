output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.ec2_asg.alb_dns_name
}

output "kms_key_arns" {
  description = "ARNs of customer-managed KMS keys by data domain"
  value       = module.kms.key_arns
}

output "cloudtrail_arn" {
  description = "ARN of the CloudTrail trail"
  value       = module.logging_monitoring.cloudtrail_arn
}

output "s3_bucket_names" {
  description = "Names of all S3 buckets created"
  value       = module.s3_secure.bucket_names
}

output "iam_role_arns" {
  description = "ARNs of IAM roles by purpose"
  value       = module.iam.role_arns
}
