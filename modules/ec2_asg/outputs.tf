output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.app.dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer."
  value       = aws_lb.app.arn
}

output "target_group_arn" {
  description = "ARN of the ALB Target Group."
  value       = aws_lb_target_group.app.arn
}

output "launch_template_id" {
  description = "ID of the EC2 Launch Template."
  value       = aws_launch_template.app.id
}

output "asg_name" {
  description = "Name of the Auto Scaling Group."
  value       = aws_autoscaling_group.app.name
}

output "waf_web_acl_arn" {
  description = "ARN of the WAFv2 Web ACL associated with the ALB."
  value       = aws_wafv2_web_acl.app.arn
}
