output "vpc_id" {
  description = "The ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "The primary IPv4 CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "List of IDs of the public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of IDs of the private subnets."
  value       = aws_subnet.private[*].id
}

output "nat_gateway_ids" {
  description = "List of IDs of the NAT Gateways."
  value       = aws_nat_gateway.this[*].id
}

output "flow_log_group_name" {
  description = "Name of the CloudWatch Log Group used for VPC Flow Logs."
  value       = aws_cloudwatch_log_group.flow_logs.name
}

output "s3_endpoint_id" {
  description = "ID of the VPC Gateway Endpoint for S3."
  value       = aws_vpc_endpoint.s3.id
}

output "ssm_endpoint_ids" {
  description = "Map of interface endpoint IDs keyed by service name (ssm, ec2messages, ssmmessages)."
  value       = { for k, v in aws_vpc_endpoint.interface : k => v.id }
}
