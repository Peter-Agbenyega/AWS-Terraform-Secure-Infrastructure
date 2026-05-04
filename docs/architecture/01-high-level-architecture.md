# High-Level Architecture

This document describes the high-level architecture of the AWS Terraform Secure Infrastructure. The design prioritizes defense-in-depth, least privilege, and full auditability across every layer.

```mermaid
graph TB
    Internet["Internet"]

    subgraph "Edge Layer"
        Route53["Route 53\n(DNS + Health Checks)"]
        WAF["AWS WAF\n(Web ACL)"]
    end

    subgraph "Public Subnets (Multi-AZ)"
        ALB["Application Load Balancer\n(HTTPS/TLS Termination)"]
    end

    subgraph "Private Subnets (Multi-AZ)"
        ASG["Auto Scaling Group"]
        EC2["EC2 Instances\n(Amazon Linux 2023)"]
    end

    subgraph "Storage"
        S3["S3 Buckets\n(Versioned, Encrypted)"]
    end

    subgraph "Security & Logging"
        direction TB
        CloudTrail["AWS CloudTrail\n(API Audit Logs)"]
        Config["AWS Config\n(Resource Compliance)"]
        GuardDuty["Amazon GuardDuty\n(Threat Detection)"]
        SecurityHub["AWS Security Hub\n(Aggregated Findings)"]
    end

    KMS["AWS KMS\n(Customer-Managed Keys)"]

    Internet --> Route53
    Route53 --> WAF
    WAF --> ALB
    ALB --> ASG
    ASG --> EC2
    EC2 --> S3

    CloudTrail --> SecurityHub
    Config --> SecurityHub
    GuardDuty --> SecurityHub

    KMS -.->|"Encryption at rest"| S3
    KMS -.->|"Encryption at rest"| CloudTrail
    KMS -.->|"EBS volume encryption"| EC2
```

---

## Layer Descriptions

### Edge Layer

**Route 53** serves as the authoritative DNS for all public-facing endpoints. Health checks are configured to route traffic away from unhealthy targets automatically, providing DNS-based failover across regions.

**AWS WAF** (Web Application Firewall) sits in front of the Application Load Balancer and enforces a managed Web ACL. Rules include AWS Managed Rule Groups (Core Rule Set, Known Bad Inputs), rate limiting, and geo-restriction where applicable. All blocked and sampled requests are logged to S3 and CloudWatch Logs.

### Public Subnet Layer

**Application Load Balancer (ALB)** terminates inbound HTTPS connections using an ACM-managed TLS certificate. It enforces a minimum TLS 1.2 policy, applies security headers, and forwards traffic over an encrypted connection to targets in the private subnets. Access logs are shipped to a dedicated S3 bucket.

### Private Subnet Layer

**Auto Scaling Group (ASG)** manages EC2 instance lifecycle, scaling horizontally in response to CPU and request-count metrics. Launch templates pin the AMI to a hardened Amazon Linux 2023 image and attach the EC2 instance profile for IAM-based access to downstream services (S3, SSM, CloudWatch).

**EC2 Instances** never have public IP addresses or SSH open to the internet. Remote access is exclusively through AWS Systems Manager Session Manager, eliminating bastion hosts and inbound port 22.

### Storage Layer

**S3 Buckets** store application assets, access logs, and configuration artifacts. All buckets enforce:
- Server-side encryption with AWS KMS customer-managed keys (SSE-KMS)
- Versioning enabled for object recovery
- Public access blocked at the account and bucket level
- Object lifecycle policies to transition cold data to Glacier

### Security & Logging Plane

**AWS CloudTrail** records every AWS API call (management events and S3 data events) to an immutable, KMS-encrypted S3 bucket with log file integrity validation enabled.

**AWS Config** continuously evaluates resource configurations against a library of managed and custom rules, recording configuration change history and triggering auto-remediation for non-compliant resources.

**Amazon GuardDuty** performs intelligent threat detection by analyzing VPC Flow Logs, DNS query logs, and CloudTrail events using ML-based anomaly detection and known-bad-IP threat intelligence feeds.

**AWS Security Hub** aggregates findings from GuardDuty, Config, and CloudTrail into a single pane of glass, mapped to the NIST 800-53 and CIS AWS Foundations Benchmark standards.

### Cross-Cutting: KMS

**AWS KMS** with customer-managed keys (CMKs) provides encryption at rest for S3, EBS volumes, CloudTrail logs, and SSM Parameter Store secrets. Key policies enforce separation of duties: the application role can use the key to encrypt/decrypt, but only the key administrator role can manage key rotation and policy updates. Automatic key rotation is enabled on all CMKs.
