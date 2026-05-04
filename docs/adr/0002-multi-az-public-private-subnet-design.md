# ADR 0002: Multi-AZ Public/Private Subnet Design

## Status

Accepted

## Context

The network architecture must satisfy two competing concerns: **network isolation** (separating internet-facing components from compute workloads) and **high availability** (surviving the loss of a single AWS Availability Zone without service interruption). This aligns with NIST SP 800-53 control **SC-7 (Boundary Protection)**, which requires that information systems implement managed interfaces at network boundaries.

Options considered:

- **Single-AZ flat network**: Lowest cost, but a single AZ failure or subnet misconfiguration can expose all workloads. Fails SC-7 layering requirements.
- **Multi-AZ with a single public/private pair**: Better availability, but does not survive full AZ loss without cross-AZ traffic.
- **3-AZ public/private design with per-AZ NAT Gateways**: Full AZ independence for both ingress and egress paths. Higher cost, but production-grade fault tolerance.
- **3-AZ design with a single NAT Gateway**: Reduced cost at the expense of cross-AZ NAT traffic charges and a single point of egress failure.

The VPC CIDR (`10.0.0.0/16`) must accommodate current subnets and leave room for future expansion (e.g., intra-subnets for database tiers, VPC endpoints).

## Decision

We will deploy a **3-AZ VPC** with the following subnet layout, implemented in `modules/vpc/main.tf` via `aws_subnet` resources and an `aws_vpc` resource:

- **Public subnets** (`10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24`): Hosts only the Application Load Balancer and NAT Gateway elastic network interfaces. No compute instances are placed here. Each public subnet has `map_public_ip_on_launch = false`.
- **Private subnets** (`10.0.10.0/24`, `10.0.11.0/24`, `10.0.12.0/24`): Hosts EC2 Auto Scaling Groups, ECS tasks, and any other compute. Egress routed through NAT Gateways.
- **NAT Gateway strategy**: Controlled by the `single_nat_gateway` boolean variable. In production environments this is `false` (one NAT Gateway per AZ, each attached to its AZ's public subnet). In dev/staging environments it is `true` (one shared NAT Gateway) to minimize cost.

Route tables are managed with `aws_route_table` and `aws_route_table_association` resources, one per subnet.

## Consequences

**Positive:**
- Loss of any single AZ does not disrupt ingress or egress routing in production.
- Public/private separation enforces SC-7 boundary protection; compute instances have no direct internet exposure.
- The `single_nat_gateway` toggle allows cost-conscious non-production deployments without changing the module's core structure.

**Negative / Trade-offs:**
- Three NAT Gateways in production add approximately $100-150/month in base charges plus data processing fees.
- Adding a fourth subnet tier (e.g., isolated database subnets) requires additional CIDR planning and route table entries.
- Cross-AZ data transfer costs apply to any traffic that traverses AZ boundaries despite the per-AZ NAT design.
