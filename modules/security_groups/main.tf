data "aws_vpc" "selected" {
  id = var.vpc_id
}

locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# ---------------------------------------------------------------------------
# ALB Security Group
# ---------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-${var.environment}-alb-sg"
  description = "Security group for the Application Load Balancer. Accepts public HTTPS/HTTP traffic and forwards only to the app instance SG."
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-alb-sg"
  })
}

# ALB ingress – HTTPS from the internet
resource "aws_vpc_security_group_ingress_rule" "alb_ingress_https" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow inbound HTTPS from the internet."
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-alb-ingress-https"
  })
}

# ALB ingress – HTTP from the internet (redirect to HTTPS)
resource "aws_vpc_security_group_ingress_rule" "alb_ingress_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow inbound HTTP from the internet for redirect to HTTPS."
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-alb-ingress-http"
  })
}

# ALB egress – HTTPS to app instance SG only
resource "aws_vpc_security_group_egress_rule" "alb_egress_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Allow outbound HTTPS to app instances only."
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.app.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-alb-egress-app"
  })
}

# ---------------------------------------------------------------------------
# App Instance Security Group
# ---------------------------------------------------------------------------
resource "aws_security_group" "app" {
  name        = "${var.project_name}-${var.environment}-app-sg"
  description = "Security group for application instances. Accepts HTTPS only from the ALB; outbound HTTPS allowed for updates and AWS endpoint calls."
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-app-sg"
  })
}

# App ingress – HTTPS from ALB SG only
resource "aws_vpc_security_group_ingress_rule" "app_ingress_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "Allow inbound HTTPS from the ALB security group only."
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.alb.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-app-ingress-alb"
  })
}

# App egress – HTTPS to the internet (OS/package updates, AWS public endpoints)
resource "aws_vpc_security_group_egress_rule" "app_egress_https" {
  security_group_id = aws_security_group.app.id
  description       = "Allow outbound HTTPS for OS updates and AWS public endpoint calls."
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-app-egress-https"
  })
}

# ---------------------------------------------------------------------------
# VPC Endpoint Security Group
# ---------------------------------------------------------------------------
resource "aws_security_group" "vpc_endpoint" {
  name        = "${var.project_name}-${var.environment}-vpce-sg"
  description = "Security group for VPC Interface Endpoints. Accepts HTTPS from app instances and from within the VPC CIDR."
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-vpce-sg"
  })
}

# VPC Endpoint ingress – HTTPS from app instance SG
resource "aws_vpc_security_group_ingress_rule" "vpce_ingress_from_app" {
  security_group_id            = aws_security_group.vpc_endpoint.id
  description                  = "Allow inbound HTTPS from app instance security group."
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.app.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-vpce-ingress-app"
  })
}

# VPC Endpoint ingress – HTTPS from VPC CIDR (covers Lambda, ECS tasks, etc.)
resource "aws_vpc_security_group_ingress_rule" "vpce_ingress_from_vpc" {
  security_group_id = aws_security_group.vpc_endpoint.id
  description       = "Allow inbound HTTPS from the entire VPC CIDR."
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  cidr_ipv4         = data.aws_vpc.selected.cidr_block

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-vpce-ingress-vpc"
  })
}

# ---------------------------------------------------------------------------
# Admin Security Group
# ---------------------------------------------------------------------------
resource "aws_security_group" "admin" {
  name        = "${var.project_name}-${var.environment}-admin-sg"
  description = "Security group for administrative access. SSH ingress is restricted to explicitly approved CIDR ranges only."
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-admin-sg"
  })
}

# Admin ingress – SSH from approved CIDRs only (one rule per CIDR)
resource "aws_vpc_security_group_ingress_rule" "admin_ingress_ssh" {
  for_each = toset(var.allowed_admin_cidrs)

  security_group_id = aws_security_group.admin.id
  description       = "Allow inbound SSH from approved admin CIDR: ${each.value}."
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  cidr_ipv4         = each.value

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-admin-ingress-ssh-${replace(each.value, "/", "-")}"
  })
}
