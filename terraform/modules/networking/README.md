# Networking Module (`modules/networking`)

## Overview

The **Networking Module** establishes the core AWS Virtual Private Cloud (VPC) network topology for the FixMyCity application across two Availability Zones in `us-east-1` (or configured region). It isolates compute, database, and ingress tiers using public and private subnets, provisions managed internet and NAT gateways, and configures a cost-free VPC Gateway Endpoint for Amazon S3.

## Architectural Architecture

- **VPC**: `10.0.0.0/16` with DNS support and DNS hostnames enabled.
- **Subnet Distribution (across 2 AZs)**:
  - **Public Subnets (2x)**: `10.0.1.0/24` and `10.0.2.0/24` (Hosts ALB, NAT Gateway).
  - **Application Private Subnets (2x)**: `10.0.11.0/24` and `10.0.12.0/24` (Hosts ECS EC2 container nodes).
  - **Database Private Subnets (2x)**: `10.0.21.0/24` and `10.0.22.0/24` (Hosts RDS MySQL cluster).
- **Gateways & Routing**:
  - **Internet Gateway (IGW)** attached to public subnets for external ingress/egress.
  - **Single Managed NAT Gateway** (+ Elastic IP) deployed in Public Subnet 1 to provide secure outbound internet access for the private app subnets (pulling container images, contacting SSM).
  - **Isolated DB Route Table**: DB subnets have no default route (`0.0.0.0/0`), ensuring the database is unreachable from the internet.
  - **S3 Gateway VPC Endpoint**: Attached to app and db private route tables for private S3 traffic without NAT data charges.

## Learner Lab Notes & Deviations

- **Single NAT Gateway**: Deployed in a single AZ rather than Multi-AZ to stay within the strict AWS Learner Lab hourly budget and Elastic IP limits.
- **Dynamic AZ Allocation**: Slices the first two available AZs from `data.aws_availability_zones` to avoid hardcoding zone letters.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_vpc.main` | Resource | Main VPC (`10.0.0.0/16`) |
| `aws_internet_gateway.main` | Resource | Internet Gateway for public egress/ingress |
| `aws_subnet.public[0..1]` | Resource | Two public subnets with public IP auto-assignment |
| `aws_subnet.app[0..1]` | Resource | Two private subnets for application compute |
| `aws_subnet.db[0..1]` | Resource | Two private subnets for RDS MySQL |
| `aws_eip.nat` | Resource | Elastic IP for the NAT Gateway |
| `aws_nat_gateway.main` | Resource | NAT Gateway for app private outbound traffic |
| `aws_route_table.public` | Resource | Public route table routing `0.0.0.0/0` to IGW |
| `aws_route_table.app_private` | Resource | Private route table routing `0.0.0.0/0` to NAT Gateway |
| `aws_route_table.db_private` | Resource | Private route table with no internet route |
| `aws_route_table_association.*`| Resources | Associations binding subnets to respective route tables |
| `aws_vpc_endpoint.s3` | Resource | Gateway VPC Endpoint for private Amazon S3 access |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix (e.g. `fixmycity`) |
| `environment` | `string` | - | yes | Target deployment environment (e.g. `dev`) |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | no | Base CIDR block for the VPC |
| `public_subnet_cidrs` | `list(string)` | `["10.0.1.0/24", "10.0.2.0/24"]` | no | CIDR blocks for the two public subnets |
| `app_subnet_cidrs` | `list(string)` | `["10.0.11.0/24", "10.0.12.0/24"]` | no | CIDR blocks for the two application private subnets |
| `db_subnet_cidrs` | `list(string)` | `["10.0.21.0/24", "10.0.22.0/24"]` | no | CIDR blocks for the two database private subnets |

## Outputs

| Name | Description |
|:---|:---|
| `vpc_id` | The ID of the VPC |
| `vpc_cidr_block` | The CIDR block of the VPC |
| `public_subnet_ids` | List of IDs of the two public subnets |
| `app_subnet_ids` | List of IDs of the two application private subnets |
| `db_subnet_ids` | List of IDs of the two database private subnets |
| `s3_endpoint_id` | The ID of the S3 Gateway VPC Endpoint |

## Usage Example

```hcl
module "networking" {
  source = "../../modules/networking"

  project_name = "fixmycity"
  environment  = "dev"
}
```
