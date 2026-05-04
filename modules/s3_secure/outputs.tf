output "bucket_names" {
  description = "Map of bucket purpose to bucket name."
  value       = { for purpose, bucket in aws_s3_bucket.this : purpose => bucket.bucket }
}

output "bucket_arns" {
  description = "Map of bucket purpose to bucket ARN."
  value       = { for purpose, bucket in aws_s3_bucket.this : purpose => bucket.arn }
}

output "bucket_ids" {
  description = "Map of bucket purpose to bucket ID (same as bucket name for AWS S3)."
  value       = { for purpose, bucket in aws_s3_bucket.this : purpose => bucket.id }
}
