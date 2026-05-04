# Cost Analysis

**Project:** AWS Terraform Secure Infrastructure
**Region:** us-east-1
**Scenario:** Small production deployment (2x t3.small, 1 NAT Gateway, ALB, ~50 GB S3)

> Prices based on AWS published pricing for us-east-1 as of 2024. Use the [AWS Pricing Calculator](https://calculator.aws/) for precise estimates tailored to your actual usage patterns.

---

## Table of Contents

1. [Monthly Cost Breakdown](#monthly-cost-breakdown)
2. [Total Estimate](#total-estimate)
3. [Cost Optimization Toggles](#cost-optimization-toggles)
4. [Notes and Assumptions](#notes-and-assumptions)

---

## Monthly Cost Breakdown

### Compute

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| EC2 t3.small | On-Demand, Linux | $0.0208/hr | 2 instances x 730 hrs | **$30.37** |

*Breakdown per instance: $0.0208 × 730 = $15.18/month × 2 = $30.37/month*

---

### Networking

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| NAT Gateway | 1 gateway, us-east-1 | $0.045/hr | 730 hrs | $32.85 |
| NAT Gateway data processing | Estimate 10 GB/month | $0.045/GB | 10 GB | $0.45 |
| **NAT Gateway subtotal** | | | | **$33.30** |

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| Application Load Balancer | Fixed hourly charge | $0.0225/hr | 730 hrs | $16.43 |
| ALB LCU charges | Estimate 1 LCU/hr (light traffic) | $0.008/LCU-hr | 730 LCU-hrs | $5.84 |
| **ALB subtotal** | | | | **$22.27** |

---

### Storage

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| S3 Standard | First 50 TB | $0.023/GB | 50 GB | **$1.15** |
| S3 GET requests | Estimate 100,000 requests | $0.0004/1,000 | 100 | $0.04 |
| S3 PUT requests | Estimate 10,000 requests | $0.005/1,000 | 10 | $0.05 |
| **S3 subtotal** | | | | **$1.24** |

---

### Security Services

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| CloudTrail | First trail (management events) | Free | 1 trail | $0.00 |
| CloudTrail data events | S3/Lambda data events (if enabled) | $0.10/100,000 events | Optional | $0.00–$5.00 |
| **CloudTrail subtotal** | | | | **$0.00–$5.00** |

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| GuardDuty | First 500 GB of CloudTrail data | $4.00/GB | ~5 GB estimated | $20.00 |
| GuardDuty VPC Flow Logs analysis | $1.00/GB for first 500 GB | ~5 GB estimated | $5.00 | |
| GuardDuty DNS query logs | $1.00/GB | ~1 GB estimated | $1.00 | |
| **GuardDuty subtotal** | | | | **~$10.00–$30.00** |

*GuardDuty pricing is highly volume-dependent. A small account with low API activity typically falls in the $10–$30/month range. New accounts receive a 30-day free trial.*

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| AWS Config recording | $0.003/configuration item | ~500 items/month | $1.50 | |
| AWS Config rules evaluations | $0.001/rule evaluation | ~2,000/month (10 rules) | $2.00 | |
| **AWS Config subtotal** | | | | **~$3.50** |

*Config cost scales with the number of supported resource types being tracked and the frequency of changes.*

---

### Encryption

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| KMS CMK (Customer Managed Key) | Per key per month | $1.00/key | 3 keys (S3, CloudTrail, EBS) | $3.00 |
| KMS API requests | First 20,000 free; then $0.03/10,000 | ~50,000 requests | $0.09 | |
| **KMS subtotal** | | | | **~$3.09** |

---

### Observability

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| CloudWatch Logs ingestion | VPC Flow Logs + CloudTrail + app logs | $0.50/GB | ~5 GB | $2.50 |
| CloudWatch Logs storage | After 5 GB free tier | $0.03/GB | 5 GB retained | $0.15 |
| CloudWatch Alarms | Standard resolution alarms | $0.10/alarm/month | 10 alarms | $1.00 |
| CloudWatch Metrics | Custom metrics (optional) | $0.30/metric | 0 | $0.00 |
| **CloudWatch subtotal** | | | | **~$3.65** |

---

### Data Transfer

| Resource | Specification | Unit Price | Quantity | Monthly Cost |
|----------|--------------|-----------|----------|-------------|
| Data transfer out (internet) | First 1 GB free | $0.09/GB | ~10 GB | **$0.90** |

---

## Total Estimate

| Category | Low Estimate | High Estimate |
|----------|-------------|--------------|
| Compute (EC2) | $30.37 | $30.37 |
| NAT Gateway | $33.30 | $40.00 |
| ALB | $20.00 | $30.00 |
| S3 Storage | $1.24 | $2.00 |
| CloudTrail | $0.00 | $5.00 |
| GuardDuty | $10.00 | $30.00 |
| AWS Config | $3.50 | $7.00 |
| KMS | $3.09 | $5.00 |
| CloudWatch | $3.65 | $6.00 |
| Data Transfer | $0.90 | $2.00 |
| **Total** | **~$106/month** | **~$157/month** |

**Estimated annual cost range: ~$1,272 – $1,884/year**

---

## Cost Optimization Toggles

The following configuration options can significantly reduce costs, particularly for non-production environments.

### 1. Single NAT Gateway (`single_nat_gateway = true`)

**Savings: ~$65–$70/month** (removes 2 of 3 NAT Gateways in a 3-AZ deployment)

By default this project deploys one NAT Gateway per Availability Zone for high availability. For development and staging environments where HA is not required, a single NAT Gateway can be used:

```hcl
# terraform.tfvars
single_nat_gateway = true
```

**Trade-off:** If the AZ hosting the NAT Gateway fails, instances in other AZs lose outbound internet access. Do not use in production.

---

### 2. EC2 Instance Scheduler

**Savings: 40–65% on compute costs** (for non-production environments)

Use AWS Instance Scheduler or a Lambda-based solution to stop EC2 instances outside of working hours (e.g., 8 PM – 8 AM on weekdays, all weekend).

A development environment running 12 hours/day, 5 days/week uses approximately:
- 260 hours/month instead of 730 hours/month (64% reduction)
- 2x t3.small: $15.18 × 2 × (260/730) = **~$10.82/month** (saving ~$19.55/month)

---

### 3. S3 Lifecycle Policies

**Savings: 50–80% on long-term log storage**

CloudTrail and VPC Flow Logs can accumulate rapidly. Apply lifecycle rules to transition older objects to cheaper storage classes:

| Transition | Timing | Storage Cost |
|-----------|--------|-------------|
| S3 Standard | 0–30 days | $0.023/GB |
| S3 Standard-IA | 30–90 days | $0.0125/GB |
| S3 Glacier Instant Retrieval | 90–365 days | $0.004/GB |
| S3 Glacier Deep Archive | 365+ days | $0.00099/GB |

The `s3_secure` module supports lifecycle configuration. Set appropriate retention periods in your `terraform.tfvars`.

---

### 4. Reserved Instances (EC2)

**Savings: 30–40% on EC2 compute**

For stable, long-running production workloads, purchasing Reserved Instances provides significant discounts:

| Commitment | Upfront | Monthly (t3.small) | Savings vs. On-Demand |
|-----------|---------|-------------------|----------------------|
| On-Demand | $0 | $15.18 | — |
| 1-year, No Upfront | $0 | $10.80 | ~29% |
| 1-year, All Upfront | $116 | $9.67 | ~36% |
| 3-year, All Upfront | $196 | $5.44 | ~64% |

*Prices are approximate. Verify current RI pricing in the AWS console before purchasing.*

For workloads with variable capacity, consider **Compute Savings Plans** (1 or 3 year commitment), which offer similar discounts with more flexibility across instance families and regions.

---

### 5. GuardDuty Malware Protection Scope

GuardDuty charges separately for Malware Protection EBS volume scanning. If your workloads do not require this feature, it can be disabled per-account to reduce GuardDuty costs.

---

## Notes and Assumptions

- All prices are for the **us-east-1 (N. Virginia)** region. Prices vary by region.
- **Free tier** discounts are not included. New AWS accounts may receive 12 months of free tier usage for some services.
- **Data transfer** costs between AWS services within the same region are generally free (e.g., EC2 to S3).
- **CloudTrail management events** for a single trail are free. Data events (S3 object-level and Lambda invocation events) incur additional charges if enabled.
- GuardDuty, Config, and Security Hub costs are highly dependent on account activity and the number of resources. The estimates above are for a small, low-activity deployment.
- Use the [AWS Pricing Calculator](https://calculator.aws/) to model your specific usage patterns with current pricing.
