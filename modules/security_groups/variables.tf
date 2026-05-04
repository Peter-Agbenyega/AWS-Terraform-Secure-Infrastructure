variable "project_name" {
  description = "Name of the project. Used in resource naming and tagging."
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g., dev, staging, prod)."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC in which to create the security groups."
  type        = string
}

variable "allowed_admin_cidrs" {
  description = "List of CIDR blocks permitted to reach the admin (SSH) security group. The catch-all 0.0.0.0/0 is explicitly prohibited."
  type        = list(string)

  validation {
    condition     = !contains(var.allowed_admin_cidrs, "0.0.0.0/0")
    error_message = "The CIDR block '0.0.0.0/0' is not allowed in allowed_admin_cidrs. Provide specific, restricted CIDR ranges."
  }
}
