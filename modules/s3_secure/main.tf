# -----------------------------------------------------------------------
# Random suffix for globally-unique bucket names
# -----------------------------------------------------------------------
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

locals {
  suffix = random_id.bucket_suffix.hex

  # Convert the list to a set so for_each can consume it
  bucket_set = toset(var.bucket_purposes)
}

# -----------------------------------------------------------------------
# S3 Buckets
# -----------------------------------------------------------------------
#tfsec:ignore:aws-s3-enable-bucket-logging -- The log-destination bucket cannot log to itself; all other buckets log to the dedicated logs bucket
resource "aws_s3_bucket" "this" {
  for_each = local.bucket_set

  bucket        = "${var.project_name}-${var.environment}-${each.value}-${local.suffix}"
  force_destroy = false

  tags = {
    Name        = "${var.project_name}-${var.environment}-${each.value}"
    Environment = var.environment
    Purpose     = each.value
    ManagedBy   = "terraform"
  }
}

# -----------------------------------------------------------------------
# Block all public access
# -----------------------------------------------------------------------
resource "aws_s3_bucket_public_access_block" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------
# Ownership controls — disable ACLs (BucketOwnerEnforced)
# -----------------------------------------------------------------------
resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }

  depends_on = [aws_s3_bucket_public_access_block.this]
}

# -----------------------------------------------------------------------
# Server-side encryption — SSE-KMS with bucket key enabled
# -----------------------------------------------------------------------
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

# -----------------------------------------------------------------------
# Versioning
# -----------------------------------------------------------------------
resource "aws_s3_bucket_versioning" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}

# -----------------------------------------------------------------------
# Lifecycle configuration
# -----------------------------------------------------------------------
resource "aws_s3_bucket_lifecycle_configuration" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id

  # Depend on versioning being enabled so the noncurrent rule takes effect
  depends_on = [aws_s3_bucket_versioning.this]

  rule {
    id     = "tiered-storage-transition"
    status = "Enabled"

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    noncurrent_version_expiration {
      noncurrent_days = 365
    }
  }
}

# -----------------------------------------------------------------------
# Access logging — skip the log bucket itself to avoid a circular ref
# -----------------------------------------------------------------------
resource "aws_s3_bucket_logging" "this" {
  # Only attach logging to buckets that are NOT the designated log bucket
  for_each = {
    for purpose in var.bucket_purposes : purpose => purpose
    if purpose != var.log_bucket_purpose
  }

  bucket = aws_s3_bucket.this[each.key].id

  target_bucket = aws_s3_bucket.this[var.log_bucket_purpose].id
  target_prefix = "${each.value}/"
}

# -----------------------------------------------------------------------
# Bucket policies
# -----------------------------------------------------------------------
data "aws_iam_policy_document" "bucket_policy" {
  for_each = local.bucket_set

  # Statement 1 — deny HTTP (non-TLS) requests
  statement {
    sid    = "DenyNonTLS"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.this[each.key].arn,
      "${aws_s3_bucket.this[each.key].arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  # Statement 2 — deny uploads that do not specify KMS encryption
  statement {
    sid    = "DenyNonKMSUploads"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:PutObject"]

    resources = ["${aws_s3_bucket.this[each.key].arn}/*"]

    condition {
      test     = "StringNotEquals"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["aws:kms"]
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  for_each = local.bucket_set

  bucket = aws_s3_bucket.this[each.key].id
  policy = data.aws_iam_policy_document.bucket_policy[each.key].json

  # Public access block must be in place before the policy is attached
  depends_on = [aws_s3_bucket_public_access_block.this]
}
