output "alb_security_group_id" {
  description = "ID of the ALB security group."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "ID of the app instance security group."
  value       = aws_security_group.app.id
}

output "vpc_endpoint_security_group_id" {
  description = "ID of the VPC endpoint security group."
  value       = aws_security_group.vpc_endpoint.id
}

output "admin_security_group_id" {
  description = "ID of the admin security group."
  value       = aws_security_group.admin.id
}
