# Network Topology

This document describes the VPC network topology, including subnet layout across three Availability Zones, internet egress and ingress paths, and VPC endpoints used to keep traffic off the public internet.

```mermaid
graph LR
    IGW["Internet Gateway"]

    subgraph "VPC — 10.0.0.0/16"
        subgraph "us-east-1a"
            PUB_A["Public Subnet\n10.0.0.0/24"]
            NAT_A["NAT Gateway A"]
            PRIV_A["Private Subnet\n10.0.10.0/24"]
        end

        subgraph "us-east-1b"
            PUB_B["Public Subnet\n10.0.1.0/24"]
            NAT_B["NAT Gateway B"]
            PRIV_B["Private Subnet\n10.0.11.0/24"]
        end

        subgraph "us-east-1c"
            PUB_C["Public Subnet\n10.0.2.0/24"]
            NAT_C["NAT Gateway C"]
            PRIV_C["Private Subnet\n10.0.12.0/24"]
        end

        EP_S3["VPC Endpoint\nS3 Gateway"]
        EP_SSM["VPC Endpoint\nSSM Interface"]
        EP_SSMMSG["VPC Endpoint\nSSM Messages Interface"]
        EP_EC2MSG["VPC Endpoint\nEC2 Messages Interface"]
    end

    IGW --> PUB_A
    IGW --> PUB_B
    IGW --> PUB_C

    PUB_A --> NAT_A
    PUB_B --> NAT_B
    PUB_C --> NAT_C

    NAT_A --> PRIV_A
    NAT_B --> PRIV_B
    NAT_C --> PRIV_C

    PRIV_A -.->|"Gateway route"| EP_S3
    PRIV_B -.->|"Gateway route"| EP_S3
    PRIV_C -.->|"Gateway route"| EP_S3

    PRIV_A -.->|"Private DNS"| EP_SSM
    PRIV_B -.->|"Private DNS"| EP_SSM
    PRIV_C -.->|"Private DNS"| EP_SSM

    PRIV_A -.->|"Private DNS"| EP_SSMMSG
    PRIV_B -.->|"Private DNS"| EP_SSMMSG
    PRIV_C -.->|"Private DNS"| EP_SSMMSG

    PRIV_A -.->|"Private DNS"| EP_EC2MSG
    PRIV_B -.->|"Private DNS"| EP_EC2MSG
    PRIV_C -.->|"Private DNS"| EP_EC2MSG
```

---

## Subnet Reference Table

| Subnet | CIDR | AZ | Type | Purpose |
|---|---|---|---|---|
| public-subnet-1a | 10.0.0.0/24 | us-east-1a | Public | ALB nodes, NAT Gateway |
| public-subnet-1b | 10.0.1.0/24 | us-east-1b | Public | ALB nodes, NAT Gateway |
| public-subnet-1c | 10.0.2.0/24 | us-east-1c | Public | ALB nodes, NAT Gateway |
| private-subnet-1a | 10.0.10.0/24 | us-east-1a | Private | EC2 / ASG workload instances |
| private-subnet-1b | 10.0.11.0/24 | us-east-1b | Private | EC2 / ASG workload instances |
| private-subnet-1c | 10.0.12.0/24 | us-east-1c | Private | EC2 / ASG workload instances |

---

## Design Decisions

### Multi-AZ Layout

All tiers span three Availability Zones to eliminate single points of failure. The ALB distributes traffic across healthy targets in all three AZs; if one AZ becomes impaired, the ASG automatically launches replacement capacity in the remaining AZs.

### Internet Gateway and Public Subnets

The Internet Gateway (IGW) is attached to the VPC and a public route (`0.0.0.0/0 → igw-*`) exists only in the public subnet route tables. EC2 instances in private subnets have no default route to the IGW and cannot receive unsolicited inbound connections from the internet.

### NAT Gateways

A NAT Gateway is deployed in each public subnet (one per AZ) to provide resilient outbound-only internet access for private subnet workloads (e.g., OS package updates, external API calls). Using per-AZ NAT Gateways avoids cross-AZ data transfer charges and prevents an AZ failure from blocking all outbound traffic.

### VPC Endpoints

Two categories of VPC endpoints eliminate the need for traffic to traverse the public internet:

- **S3 Gateway Endpoint**: A route-table-level construct that directs all S3 API traffic from private subnets directly to S3 within the AWS network. No additional cost; the endpoint policy restricts access to buckets owned by this account.
- **SSM Interface Endpoints** (`ssm`, `ssmmessages`, `ec2messages`): These PrivateLink endpoints allow Systems Manager Session Manager to reach EC2 instances in private subnets without a NAT Gateway or public IP. Security groups on the endpoints restrict inbound 443 to the private subnet CIDRs only.

### Security Groups and NACLs

Security groups act as stateful, instance-level firewalls:
- **ALB SG**: Inbound 443 from `0.0.0.0/0`; outbound to EC2 SG only.
- **EC2 SG**: Inbound from ALB SG on the application port only; outbound 443 to VPC endpoint SGs and S3 prefix list.
- **VPC Endpoint SG**: Inbound 443 from private subnet CIDRs; no outbound rules needed (stateful).

Network ACLs provide a stateless second layer of defense, blocking known-malicious CIDRs at the subnet boundary.
