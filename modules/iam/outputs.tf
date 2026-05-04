output "role_arns" {
  description = "Map of IAM role ARNs created by this module. 'ec2_instance_profile' is always present; 'ci_cd_role' is empty string when GitHub OIDC is disabled."
  value = {
    ec2_instance_profile = aws_iam_role.ec2_instance_profile.arn
    ci_cd_role           = local.enable_github_oidc ? aws_iam_role.ci_cd[0].arn : ""
  }
}

output "instance_profile_name" {
  description = "Name of the IAM instance profile to attach to EC2 instances."
  value       = aws_iam_instance_profile.ec2.name
}

output "instance_profile_arn" {
  description = "ARN of the IAM instance profile to attach to EC2 instances."
  value       = aws_iam_instance_profile.ec2.arn
}

output "password_policy_configured" {
  description = "True when the account-level IAM password policy has been applied by this module."
  value       = true

  depends_on = [aws_iam_account_password_policy.this]
}

output "access_analyzer_arn" {
  description = "ARN of the IAM Access Analyzer created for the account."
  value       = aws_accessanalyzer_analyzer.this.arn
}

output "permissions_boundary_arn" {
  description = "ARN of the permissions boundary policy to attach to human IAM users."
  value       = aws_iam_policy.human_user_boundary.arn
}
