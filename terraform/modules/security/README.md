# Security Module (`modules/security`)

## Overview

The **Security Module** provisions four tiered AWS Security Groups implementing the principle of least privilege through strict security-group chaining. Instead of relying on CIDR blocks, inbound rules reference upstream security groups, guaranteeing that only authenticated traffic from adjacent application layers can reach internal services.

## Security Architecture & Chaining

```text
Internet (0.0.0.0/0)
       │
       ▼ (Ports 80, 443)
┌─────────────────────────────────┐
│     fixmycity-sg-alb            │
└─────────────────────────────────┘
       │
       ▼ (Port 3000)
┌─────────────────────────────────┐
│     fixmycity-sg-frontend       │
└─────────────────────────────────┘
       │
       ▼ (Port 4000)
┌─────────────────────────────────┐
│     fixmycity-sg-backend        │◄──── (Port 4000 from fixmycity-sg-alb for direct API calls)
└─────────────────────────────────┘
       │
       ▼ (Port 3306)
┌─────────────────────────────────┐
│     fixmycity-sg-database       │
└─────────────────────────────────┘
```

### Inbound Rules Specification

| Security Group | Port(s) | Allowed Source | Purpose |
|:---|:---:|:---|:---|
| `fixmycity-sg-alb` | 80, 443 | `0.0.0.0/0` | External internet ingress |
| `fixmycity-sg-frontend` | 3000 | `fixmycity-sg-alb` | Web application traffic from ALB |
| `fixmycity-sg-backend` | 4000 | `fixmycity-sg-alb`, `fixmycity-sg-frontend` | Backend API traffic from ALB (/api/*) and internal frontend calls |
| `fixmycity-sg-database` | 3306 | `fixmycity-sg-backend` strictly | MySQL database queries from backend API tier |

## Technical Implementation Notes

- **Standalone Rules**: Ingress and egress rules are managed via standalone `aws_vpc_security_group_ingress_rule` and `aws_vpc_security_group_egress_rule` resources rather than inline security group blocks. This prevents cyclic dependencies during creation and destruction.
- **Outbound Egress**: All security groups permit outbound traffic (`-1` to `0.0.0.0/0`) for package downloads, image pulls, and AWS API calls.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_security_group.alb` | Resource | Security group for the Application Load Balancer |
| `aws_security_group.frontend` | Resource | Security group for the frontend container tasks |
| `aws_security_group.backend` | Resource | Security group for the backend container tasks |
| `aws_security_group.database` | Resource | Security group for the RDS MySQL instance |
| `aws_vpc_security_group_ingress_rule.*` | Resources | Chained ingress rules enforce layer isolation |
| `aws_vpc_security_group_egress_rule.*` | Resources | Unrestricted outbound egress rules |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `vpc_id` | `string` | - | yes | VPC ID where security groups reside |

## Outputs

| Name | Description |
|:---|:---|
| `alb_security_group_id` | Security group ID for Application Load Balancer |
| `frontend_security_group_id` | Security group ID for frontend tier |
| `backend_security_group_id` | Security group ID for backend tier |
| `database_security_group_id` | Security group ID for database tier |

## Usage Example

```hcl
module "security" {
  source = "../../modules/security"

  project_name = "fixmycity"
  environment  = "dev"
  vpc_id       = module.networking.vpc_id
}
```
