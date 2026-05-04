# -----------------------------------------------------------------------------
# Root Module — Orchestrates all child modules in dependency order
# -----------------------------------------------------------------------------

# --- 1. KMS: Customer-managed encryption keys (no dependencies) ---
module "kms" {
  source = "./modules/kms"

  project_name            = var.project_name
  environment             = var.environment
  deletion_window_in_days = var.kms_deletion_window_days
  key_domains             = ["s3", "ebs", "cloudwatch_logs", "cloudtrail"]
}

# --- 2. VPC: Networking foundation (depends on KMS for flow log encryption) ---
module "vpc" {
  source = "./modules/vpc"

  project_name           = var.project_name
  environment            = var.environment
  vpc_cidr               = var.vpc_cidr
  public_subnet_cidrs    = var.public_subnet_cidrs
  private_subnet_cidrs   = var.private_subnet_cidrs
  availability_zones     = var.availability_zones
  single_nat_gateway     = var.single_nat_gateway
  kms_key_arn_cloudwatch = module.kms.key_arns["cloudwatch_logs"]
}

# --- 3. Security Groups: Network access controls (depends on VPC) ---
module "security_groups" {
  source = "./modules/security_groups"

  project_name        = var.project_name
  environment         = var.environment
  vpc_id              = module.vpc.vpc_id
  allowed_admin_cidrs = var.allowed_admin_cidrs
}

# --- 4. IAM: Identity and access management (depends on S3 and KMS for policy scoping) ---
module "iam" {
  source = "./modules/iam"

  project_name   = var.project_name
  environment    = var.environment
  s3_bucket_arns = [for arn in values(module.s3_secure.bucket_arns) : arn]
  kms_key_arns   = [for arn in values(module.kms.key_arns) : arn]
  github_org     = "Peter-Agbenyega"
  github_repo    = "AWS-Terraform-Secure-Infrastructure"
}

# --- 5. S3 Secure: Encrypted, versioned, access-logged buckets (depends on KMS) ---
module "s3_secure" {
  source = "./modules/s3_secure"

  project_name       = var.project_name
  environment        = var.environment
  bucket_purposes    = ["app-data", "logs", "cloudtrail"]
  kms_key_arn        = module.kms.key_arns["s3"]
  log_bucket_purpose = "logs"
}

# --- 6. Logging & Monitoring: CloudTrail, Config, GuardDuty, Security Hub (depends on S3, KMS) ---
module "logging_monitoring" {
  source = "./modules/logging_monitoring"

  project_name              = var.project_name
  environment               = var.environment
  enable_cloudtrail         = var.enable_cloudtrail
  enable_config             = var.enable_config
  enable_guardduty          = var.enable_guardduty
  enable_security_hub       = var.enable_security_hub
  cloudtrail_s3_bucket_name = module.s3_secure.bucket_names["cloudtrail"]
  cloudtrail_kms_key_arn    = module.kms.key_arns["cloudtrail"]
  log_group_kms_key_arn     = module.kms.key_arns["cloudwatch_logs"]
  alert_email               = var.alert_email
}

# --- 7. EC2 ASG: Compute with ALB, WAF, IMDSv2 (depends on VPC, SGs, IAM, S3, KMS) ---
module "ec2_asg" {
  source = "./modules/ec2_asg"

  project_name          = var.project_name
  environment           = var.environment
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  public_subnet_ids     = module.vpc.public_subnet_ids
  instance_type         = var.instance_type
  min_size              = var.min_size
  max_size              = var.max_size
  desired_capacity      = var.desired_capacity
  instance_profile_name = module.iam.instance_profile_name
  alb_security_group_id = module.security_groups.alb_security_group_id
  app_security_group_id = module.security_groups.app_security_group_id
  kms_key_arn_ebs       = module.kms.key_arns["ebs"]
  log_bucket_name       = module.s3_secure.bucket_names["logs"]
}
