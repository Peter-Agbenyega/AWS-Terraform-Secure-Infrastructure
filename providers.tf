provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project             = var.project_name
      Environment         = var.environment
      Owner               = "Peter Christian Agbenyega"
      ManagedBy           = "Terraform"
      ComplianceFramework = "NIST-800-53,CIS-AWS-v3"
      CostCenter          = var.cost_center
    }
  }
}
