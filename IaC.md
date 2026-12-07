# FixMyCity Terraform Task Breakdown & Team Work Assignment

**Infrastructure Orchestration & Module Distribution**

## Team Member Work Distribution Overview

This document splits the 9 Terraform modules of the FixMyCity project across a 4-member engineering team, grouped by architectural dependency and logical domain.

| Team Member | Assigned Modules                                 | Focus Area                                                                                  |
| ----------- | ------------------------------------------------ | ------------------------------------------------------------------------------------------- |
| Member 1    | Networking (`networking`), Security (`security`) | Core VPC, Subnets, Routing, NAT Gateway, S3 Endpoint, and Security Group Chaining           |
| Member 2    | Storage (`storage`), Database (`database`)       | S3 Media/Archive Buckets, RDS MySQL Single-AZ, DB Subnet Group, and SSM Parameter Store     |
| Member 3    | ECR (`ecr`), ALB (`alb`), CDN (`cdn`)            | Container Registries, Application Load Balancer (Path Routing), and CloudFront Distribution |
| Member 4    | Monitoring (`monitoring`), ECS (`ecs`)           | CloudWatch Log Groups, Alarms, SNS Topics, ECS Cluster, ASG, Task Definitions, and Services |

---

## Detailed Task Breakdown by Member

### Member 1: Core Infrastructure & Network Security

#### Task 1.1: Networking Module (`modules/networking`)

**Configuration needed:**

- Create a VPC with CIDR `10.0.0.0/16`.
- Provision 2 Public Subnets, 2 App Private Subnets, and 2 DB Private Subnets across `us-east-1a` and `us-east-1b`.
- Configure an Internet Gateway (IGW) for public subnets.
- Add 1 Managed NAT Gateway in Public Subnet A for private outbound control-plane traffic.
- Add a free S3 Gateway Endpoint attached to the private route tables.

#### Task 1.2: Security Module (`modules/security`)

**Configuration needed:** Implement 4 chained Security Groups:

| Security Group          | Inbound Rule                                                           |
| ----------------------- | ---------------------------------------------------------------------- |
| `fixmycity-sg-alb`      | HTTP/HTTPS (80/443) from `0.0.0.0/0`                                   |
| `fixmycity-sg-frontend` | Port 3000 strictly from `fixmycity-sg-alb`                             |
| `fixmycity-sg-backend`  | Port 4000 strictly from `fixmycity-sg-alb` and `fixmycity-sg-frontend` |
| `fixmycity-sg-database` | MySQL (3306) strictly from `fixmycity-sg-backend`                      |

---

### Member 2: Data Persistence & Object Storage

#### Task 2.1: Storage Module (`modules/storage`)

**Configuration needed:** Provision two S3 Buckets with `force_destroy = true` and BlockPublicAccess enabled:

- **`fixmycity-media-dev`**: S3 CORS policy allowing PUT/GET from the ALB and CloudFront origins for direct browser uploads via Pre-Signed URLs.
- **`fixmycity-archives-dev`**: S3 Bucket Policy accepting ALB Access Logs and CloudWatch log exports, plus a 30-day lifecycle expiration rule.

#### Task 2.2: Database Module (`modules/database`)

**Configuration needed:**

- Provision a Single-AZ Amazon RDS MySQL instance (`db.t3.medium` or `db.t3.micro`) with 20 GiB storage inside a 2-AZ DB Subnet Group.
- Ensure Enhanced Monitoring and Multi-AZ are disabled.
- Set `skip_final_snapshot = true`.
- Store the root username/password as SecureString parameters in SSM Parameter Store.

---

### Member 3: Ingress, Delivery & Container Registries

#### Task 3.1: ECR Module (`modules/ecr`)

**Configuration needed:** Create two Amazon ECR repositories (`fixmycity-frontend` and `fixmycity-backend`) with image tag mutability set to mutable.

#### Task 3.2: ALB Module (`modules/alb`)

**Configuration needed:**

- Provision an internet-facing Application Load Balancer in public subnets with an HTTP port 80 listener.
- Create two Target Groups (Frontend on port 3000, Backend on port 4000).
- Add path-based routing rules: `/*` → Frontend, `/api/*` → Backend.
- Enable ALB Access Logs pointing to the S3 archive bucket.

#### Task 3.3: CDN Module (`modules/cdn`)

**Configuration needed:** Deploy an Amazon CloudFront distribution fronting the ALB and S3 Media bucket using Origin Access Control (OAC), terminating SSL/TLS (`*.cloudfront.net`) at the edge.

---

### Member 4: Observability, Compute Orchestration & Wiring

#### Task 4.1: Monitoring Module (`modules/monitoring`)

**Configuration needed:**

- Provision CloudWatch Log Groups (`/ecs/fixmycity-frontend` and `/ecs/fixmycity-backend`) with `retention_in_days = 7`.
- Create metric alarms: RDS CPU, ALB 5xx errors, ECS unhealthy hosts.
- Set up two SNS Topics (`fixmycity-ops-alerts` and `fixmycity-app-events`) with admin email subscriptions.

#### Task 4.2: ECS Module (`modules/ecs`)

**Configuration needed:**

- Provision an ECS Cluster and an EC2 Auto Scaling Group (2 `t3.medium` nodes across 2 AZs) using the Amazon ECS-optimized AMI and `LabInstanceProfile`.
- Create Task Definitions for frontend and backend running placeholder images (`httpd:alpine`), injecting SSM parameters, `LabRole` execution roles, and `awslogs` drivers.
- Configure ECS Services attached to the ALB target groups.

---

## Root Environment Wiring (`environments/dev/main.tf`)

### Task 5 (Integration Lead)

Combine all modules in `environments/dev/main.tf`, ensuring proper output passing, for example:

- VPC IDs and Subnet IDs from Networking to Security
- RDS endpoints to Database SSM parameters
- ECR URLs to ECS Task Definitions

```text
terraform/
├── environments/
│   └── dev/
│       ├── main.tf
│       ├── variables.tf
│       ├── terraform.tfvars
│       ├── outputs.tf
│       └── provider.tf
└── modules/
    ├── networking/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── security/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── storage/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── database/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── ecr/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── alb/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── cdn/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── monitoring/
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── ecs/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf

```
