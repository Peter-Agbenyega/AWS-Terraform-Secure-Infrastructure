output "key_arns" {
  description = "Map of data-domain name to KMS key ARN."
  value       = { for domain, key in aws_kms_key.domain : domain => key.arn }
}

output "key_ids" {
  description = "Map of data-domain name to KMS key ID."
  value       = { for domain, key in aws_kms_key.domain : domain => key.key_id }
}

output "key_aliases" {
  description = "Map of data-domain name to KMS alias name (alias/...)."
  value       = { for domain, alias in aws_kms_alias.domain : domain => alias.name }
}
