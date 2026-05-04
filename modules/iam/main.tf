###############################################################################
# Locals
###############################################################################

locals {
  name_prefix        = "${var.project_name}-${var.environment}"
  enable_github_oidc = var.github_org != ""
}

###############################################################################
# EC2 Instance Profile Role
###############################################################################

# Trust policy that allows the EC2 service to assume this role so that
# instances can obtain short-lived credentials without storing long-term keys.
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    sid     = "AllowEC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2_instance_profile" {
  name               = "${local.name_prefix}-ec2-instance-profile-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# Required for the EC2 instance profile to register with Systems Manager,
# enabling session-based access without opening inbound SSH ports and
# allowing SSM Run Command, Patch Manager, and Inventory to operate.
resource "aws_iam_role_policy_attachment" "ec2_ssm_core" {
  role       = aws_iam_role.ec2_instance_profile.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Custom inline policy granting least-privilege access to the project's
# specific S3 buckets, KMS keys, and CloudWatch for operational workloads.
data "aws_iam_policy_document" "ec2_custom" {
  # Required for the EC2 instance profile to retrieve session tokens via SSM
  # and to read application artefacts stored in the designated S3 buckets.
  statement {
    sid    = "S3ReadWrite"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
    ]
    resources = var.s3_bucket_arns
  }

  # Required for the EC2 instance profile to decrypt data at rest and to
  # generate per-object data keys when writing encrypted objects to S3.
  statement {
    sid    = "KMSUsage"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
    ]
    resources = var.kms_key_arns
  }

  # Required for the EC2 instance profile to publish custom application and
  # system metrics to CloudWatch for operational monitoring and alerting.
  statement {
    sid    = "CloudWatchMetrics"
    effect = "Allow"
    actions = [
      "cloudwatch:PutMetricData",
    ]
    # cloudwatch:PutMetricData does not support resource-level restrictions;
    # the wildcard is the only valid value accepted by IAM for this action.
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "ec2_custom" {
  name   = "${local.name_prefix}-ec2-custom-policy"
  role   = aws_iam_role.ec2_instance_profile.id
  policy = data.aws_iam_policy_document.ec2_custom.json
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${local.name_prefix}-ec2-instance-profile"
  role = aws_iam_role.ec2_instance_profile.name

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

###############################################################################
# GitHub Actions OIDC Provider and CI/CD Deployment Role (conditional)
###############################################################################

# Registers GitHub's OIDC token endpoint so that GitHub Actions workflows can
# exchange short-lived OIDC tokens for temporary AWS credentials without
# storing long-term access keys in repository secrets.
resource "aws_iam_openid_connect_provider" "github_actions" {
  count = local.enable_github_oidc ? 1 : 0

  url = "https://token.actions.githubusercontent.com"

  # GitHub's published OIDC audience for AWS integrations.
  client_id_list = ["sts.amazonaws.com"]

  # Thumbprint of the GitHub OIDC token endpoint's TLS certificate chain.
  # AWS uses this to validate tokens presented by GitHub Actions runners.
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# Trust policy that restricts which GitHub Actions workflows can assume the
# CI/CD role, scoped to a specific organisation and repository to prevent
# token substitution attacks from other GitHub-hosted repositories.
data "aws_iam_policy_document" "github_actions_assume_role" {
  count = local.enable_github_oidc ? 1 : 0

  statement {
    sid     = "GitHubOIDCAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github_actions[0].arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Locks the trust to branches and tags within the named repository only,
    # preventing workflows from other repos in the same org from assuming it.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_org}/${var.github_repo}:*"]
    }
  }
}

resource "aws_iam_role" "ci_cd" {
  count = local.enable_github_oidc ? 1 : 0

  name               = "${local.name_prefix}-ci-cd-role"
  assume_role_policy = data.aws_iam_policy_document.github_actions_assume_role[0].json

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# Inline policy granting the CI/CD role the minimum permissions needed to
# execute Terraform plan and apply operations against the remote state backend.
data "aws_iam_policy_document" "ci_cd_terraform" {
  count = local.enable_github_oidc ? 1 : 0

  # Required for Terraform to read and write state files in the S3 backend
  # bucket and to enumerate objects when listing workspace state paths.
  statement {
    sid    = "TerraformS3StateAccess"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:ListBucket",
      "s3:DeleteObject",
    ]
    resources = var.s3_bucket_arns
  }

  # Required for Terraform to acquire and release the DynamoDB state lock,
  # preventing concurrent applies from corrupting remote state.
  statement {
    sid    = "TerraformDynamoDBLock"
    effect = "Allow"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:DeleteItem",
      "dynamodb:DescribeTable",
    ]
    # The DynamoDB lock table ARN is not an input to this module; the wildcard
    # is scoped to the account by IAM and should be tightened in the root
    # module's permissions boundary if a table ARN is available.
    resources = ["*"]
  }

  # Required for Terraform and CI tooling to confirm the effective identity
  # of the assumed role before executing plan or apply steps.
  statement {
    sid    = "STSCallerIdentity"
    effect = "Allow"
    actions = [
      "sts:GetCallerIdentity",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "ci_cd_terraform" {
  count = local.enable_github_oidc ? 1 : 0

  name   = "${local.name_prefix}-ci-cd-terraform-policy"
  role   = aws_iam_role.ci_cd[0].id
  policy = data.aws_iam_policy_document.ci_cd_terraform[0].json
}

###############################################################################
# IAM Account Password Policy
###############################################################################

# Enforces a strong password policy for all IAM console users in the account,
# satisfying CIS AWS Foundations Benchmark controls for credential management.
resource "aws_iam_account_password_policy" "this" {
  minimum_password_length        = 14
  require_symbols                = true
  require_numbers                = true
  require_uppercase_characters   = true
  require_lowercase_characters   = true
  max_password_age               = 90
  password_reuse_prevention      = 24
  allow_users_to_change_password = true
}

###############################################################################
# IAM Access Analyzer
###############################################################################

# Continuously evaluates resource-based policies across the account to surface
# any unintended external access grants, supporting least-privilege governance.
resource "aws_accessanalyzer_analyzer" "this" {
  analyzer_name = "${local.name_prefix}-access-analyzer"
  type          = "ACCOUNT"

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

###############################################################################
# Permissions Boundary for Human IAM Users
###############################################################################

# Permissions boundary that must be attached to human IAM user entities to
# enforce programmatic-access governance. The explicit denies prevent console
# users from self-issuing long-term access keys or creating new IAM users,
# ensuring all machine access is handled through roles and OIDC/SSM rather
# than static credentials.
#tfsec:ignore:aws-iam-no-policy-wildcards -- Permissions boundary requires Allow * to function; specific Deny statements restrict targeted actions
data "aws_iam_policy_document" "human_user_boundary" {
  # Allow all actions by default so that the boundary does not silently
  # restrict identity policies beyond the two governed actions below.
  statement {
    sid       = "AllowAll"
    effect    = "Allow"
    actions   = ["*"]
    resources = ["*"]
  }

  # Deny the creation of long-term access keys for any IAM principal.
  # Required to enforce the policy that programmatic access must be obtained
  # through short-lived credentials (roles, OIDC, or SSM session tokens).
  statement {
    sid    = "DenyCreateAccessKey"
    effect = "Deny"
    actions = [
      "iam:CreateAccessKey",
    ]
    resources = ["*"]
  }

  # Deny the creation of new IAM users to prevent the proliferation of
  # long-term credential holders outside the governed provisioning process.
  statement {
    sid    = "DenyCreateUser"
    effect = "Deny"
    actions = [
      "iam:CreateUser",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "human_user_boundary" {
  name        = "${local.name_prefix}-human-user-permissions-boundary"
  description = "Permissions boundary for human IAM users — denies long-term credential creation to enforce programmatic access governance."
  policy      = data.aws_iam_policy_document.human_user_boundary.json

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
