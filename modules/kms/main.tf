# ---------------------------------------------------------------------------
# Data sources
# ---------------------------------------------------------------------------

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

# ---------------------------------------------------------------------------
# Local helpers
# ---------------------------------------------------------------------------

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.id
  partition  = data.aws_partition.current.partition

  # Map each domain to the AWS service principal that is allowed to use the key
  # via a kms:ViaService condition. Domains not present here receive no
  # service-principal grant (root-only admin policy still applies).
  domain_service_principals = {
    s3              = "s3.${data.aws_region.current.id}.amazonaws.com"
    ebs             = "ec2.amazonaws.com"
    cloudwatch_logs = "logs.${data.aws_region.current.id}.amazonaws.com"
    cloudtrail      = "cloudtrail.amazonaws.com"
  }
}

# ---------------------------------------------------------------------------
# KMS keys — one per domain
# ---------------------------------------------------------------------------

resource "aws_kms_key" "domain" {
  for_each = toset(var.key_domains)

  description             = "${var.project_name}/${var.environment}/${each.key} customer-managed key"
  enable_key_rotation     = true
  deletion_window_in_days = var.deletion_window_in_days

  policy = data.aws_iam_policy_document.key_policy[each.key].json

  tags = {
    Name        = "${var.project_name}-${var.environment}-${each.key}-key"
    Project     = var.project_name
    Environment = var.environment
    DataDomain  = each.key
  }
}

# ---------------------------------------------------------------------------
# Key aliases
# ---------------------------------------------------------------------------

resource "aws_kms_alias" "domain" {
  for_each = toset(var.key_domains)

  name          = "alias/${var.project_name}/${var.environment}/${each.key}"
  target_key_id = aws_kms_key.domain[each.key].key_id
}

# ---------------------------------------------------------------------------
# Key policies
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "key_policy" {
  for_each = toset(var.key_domains)

  # ---- Statement 1: Root account full administration ----------------------
  statement {
    sid    = "AllowRootFullAdmin"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  # ---- Statement 2: IAM-delegated key usage (non-root IAM principals) ----
  statement {
    sid    = "AllowIAMKeyUsage"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]

    resources = ["*"]
  }

  # ---- Statement 3: Grants management (for AWS services that need grants) -
  statement {
    sid    = "AllowGrantsManagement"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }

    actions = [
      "kms:CreateGrant",
      "kms:ListGrants",
      "kms:RevokeGrant",
    ]

    resources = ["*"]

    condition {
      test     = "Bool"
      variable = "kms:GrantIsForAWSResource"
      values   = ["true"]
    }
  }

  # ---- Statement 4 (dynamic): Service-principal grant scoped by ViaService -
  # Only emitted when the domain has a known service principal mapping.
  dynamic "statement" {
    for_each = contains(keys(local.domain_service_principals), each.key) ? [local.domain_service_principals[each.key]] : []

    content {
      sid    = "AllowServiceViaService"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = [statement.value]
      }

      actions = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey",
      ]

      resources = ["*"]

      condition {
        test     = "StringEquals"
        variable = "kms:ViaService"
        values   = [statement.value]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [local.account_id]
      }
    }
  }
}
