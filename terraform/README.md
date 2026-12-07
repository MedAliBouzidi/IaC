# FixMyCity - Terraform Infrastructure as Code (AWS Learner Lab)

This repository contains the complete Terraform Infrastructure as Code (IaC) configuration for the **FixMyCity** civic engagement platform, engineered specifically for deployment within an **AWS Academy / Learner Lab** environment (`voclabs` assumed-role account behind Organizations SCPs).

---

## Architecture Overview

The infrastructure is split into 9 modular components wired through the `environments/dev` root module. Each module contains its own dedicated documentation:

- **[networking](modules/networking/README.md)**: VPC, 6 Subnets (2 Public, 2 App, 2 DB), IGW, 1 NAT GW, S3 Gateway Endpoint.
- **[security](modules/security/README.md)**: Chained Security Groups: ALB -> Frontend (3000) -> Backend (4000) -> DB (3306).
- **[storage](modules/storage/README.md)**: S3 Media & Archives buckets via CloudFormation stacks, CORS, Policies, Lifecycle.
- **[database](modules/database/README.md)**: Single-AZ RDS MySQL 8.0 (gp3), DB Subnet Group, SSM Parameters (`overwrite = true`).
- **[ecr](modules/ecr/README.md)**: Mutable ECR container repositories for frontend and backend images.
- **[alb](modules/alb/README.md)**: Internet-facing ALB (Port 80), Target Groups (3000, 4000), Path routing (`/api/*`).
- **[cdn](modules/cdn/README.md)**: CloudFront distribution fronting ALB and S3 Media with hardcoded managed cache policies.
- **[monitoring](modules/monitoring/README.md)**: CloudWatch log groups, SNS topics (ops-alerts, app-events), metric alarms.
- **[ecs](modules/ecs/README.md)**: ECS Cluster, EC2 ASG (2x `t3.medium`), bridge network task definitions, ECS services.
- **[route53](modules/route53/README.md)**: Route 53 Hosted Zone and `A` alias records pointing to the ALB.

```
terraform/
├── README.md
├── environments/
│   └── dev/
│       ├── main.tf                 # Root module wiring all 9 modules
│       ├── outputs.tf              # Consolidated outputs (URLs, endpoints, buckets)
│       ├── providers.tf            # AWS & Random providers, default tags, region
│       ├── terraform.tfvars.example # Sample variable configurations
│       └── variables.tf            # Root input variables with validations
└── modules/
    ├── networking/README.md        # Dedicated networking module docs
    ├── security/README.md          # Dedicated security module docs
    ├── storage/README.md           # Dedicated storage module docs
    ├── database/README.md          # Dedicated database module docs
    ├── ecr/README.md               # Dedicated ecr module docs
    ├── alb/README.md               # Dedicated alb module docs
    ├── cdn/README.md               # Dedicated cdn module docs
    ├── monitoring/README.md        # Dedicated monitoring module docs
    ├── ecs/README.md               # Dedicated ecs module docs
    └── route53/README.md           # Dedicated route53 module docs
```

---

## Documentation Maintenance Policy

Whenever modifying Terraform code in any module:
1. Update the module's `variables.tf`, `main.tf`, or `outputs.tf`.
2. Concurrently update the corresponding `modules/<module>/README.md` (tables for Inputs, Outputs, Resources, and architectural notes).
3. If modifying cross-cutting concerns, environment-level variables, or root outputs, update the root `terraform/README.md` as well.

---

## Learner Lab Deviations & Workarounds from `IaC.md`

Because AWS Learner Lab accounts operate under strict Service Control Policies (SCPs) and role restrictions, several standard AWS patterns fail at apply time. The table below details every architectural deviation implemented:

| Component | `IaC.md` Baseline | Learner Lab Constraint & Deviation | Why the Override is Required |
|:---|:---|:---|:---|
| **IAM** | Custom IAM roles, policies, and instance profiles | **Zero IAM creation.** References existing `LabRole` and `LabInstanceProfile`. | `iam:CreateRole`, `iam:CreatePolicy`, and `iam:CreateInstanceProfile` are explicitly denied by the SCP. |
| **S3 Buckets** | Native `aws_s3_bucket` resource with `force_destroy = true` | Created via `aws_cloudformation_stack` (`AWS::S3::Bucket`) with `iam_role_arn = data.aws_iam_role.lab.arn`. | The SCP explicitly denies `s3:GetBucketObjectLockConfiguration`. The native Terraform `aws_s3_bucket` provider always calls this API on read, causing an immediate permission failure. |
| **S3 Deletion** | Automatic bucket emptying via `force_destroy = true` | CloudFormation does not support `force_destroy`. **Buckets must be manually emptied prior to running `terraform destroy`.** | CloudFormation stack deletion fails if S3 buckets contain any object versions. |
| **CloudFront OAC / OAI** | Origin Access Control (OAC) / Origin Access Identity (OAI) | Hardcoded managed policy IDs; default `media_access_mode = "public"` with S3 bucket policy restricted strictly to `/media/*`. Dynamic blocks support `"oac"` and `"oai"` when deployed outside the lab. | `cloudfront:CreateOriginAccessControl`, `CreateCloudFrontOriginAccessIdentity`, and `List*Policies` are denied by the SCP. |
| **CloudFront Distribution** | Active CloudFront distribution fronting ALB and S3 | Conditional creation via `enable_cdn = false` by default. | In AWS Learner Lab, neither `voclabs` nor `LabRole` has the `cloudfront:CreateDistribution` permission. Setting `enable_cdn = false` allows the entire architecture to apply cleanly, routing traffic directly to the ALB. |
| **CloudFront Policies** | Look up AWS managed cache policies via data sources | Hardcoded managed policy IDs (`CachingDisabled`, `CachingOptimized`, `AllViewer`). | `cloudfront:ListCachePolicies` and `cloudfront:ListOriginRequestPolicies` are denied by the SCP. |
| **SSL / TLS** | ACM Certificate & custom domain | AWS default `*.cloudfront.net` certificate with HTTP-to-HTTPS redirect. ALB operates on HTTP port 80. | `acm:RequestCertificate` and Route 53 hosted zone management are denied in Learner Lab. |
| **SSM Parameter Store** | Standard `aws_ssm_parameter` | Set `overwrite = true` on all 5 database parameters (`username`, `password`, `host`, `port`, `name`). | Partial applies or lab session resets leave orphaned parameters that cause `ParameterAlreadyExists` errors on re-run. |
| **RDS Database** | Multi-AZ or Enhanced Monitoring | Single-AZ MySQL 8.0, `monitoring_interval = 0`, `skip_final_snapshot = true`, `backup_retention_period = 0`. | Enhanced monitoring requires creating an IAM role (`iam:CreateRole`). Multi-AZ exceeds lab budget limits. |
| **ECS Compute** | Fargate or custom EC2 launch | EC2 Auto Scaling Group with 2x `t3.medium` instances, bridge network mode, mapped ports `80:3000` (frontend) and `80:4000` (backend), using Amazon Linux 2023 ECS-optimized AMI. | Fargate task execution roles cannot be created; existing `LabRole` and `LabInstanceProfile` must be reused. |
| **CloudFormation Role Fallback** | `iam_role_arn = data.aws_iam_role.lab.arn` | If your specific lab session rejects `iam_role_arn` on stack creation (`PassRole` restriction), remove `iam_role_arn` from `terraform/modules/storage/main.tf` so CloudFormation executes with the lab's current session permissions. | Lab role pass-role restrictions vary slightly across Academy terms. |

---

## Prerequisites & Configuration Variables

### Input Variables (`variables.tf`)

| Variable | Type | Default | Description |
|:---|:---|:---|:---|
| `project_name` | `string` | `"fixmycity"` | Identifier prefix for all resources |
| `environment` | `string` | `"dev"` | Target deployment environment |
| `aws_region` | `string` | `"us-east-1"` | Target region (validated: `us-east-1`, `us-west-2`) |
| `alert_email` | `string` | *(Required)* | Email address for CloudWatch alarm notifications via SNS |
| `db_instance_class` | `string` | `"db.t3.micro"` | RDS compute tier (Learner Lab limit: micro to large) |
| `bucket_suffix` | `string` | `""` | Suffix appended to bucket names to prevent global S3 collision |
| `cors_allowed_origins`| `list(string)` | `["*"]` | Allowed CORS origins for browser uploads |
| `media_access_mode` | `string` | `"public"` | CloudFront origin access mode (`"public"`, `"oac"`, `"oai"`) |
| `media_public_read` | `bool` | `true` | Allows public read on `/media/*` bucket prefix |
| `frontend_image` | `string` | `"httpd:alpine"`| Initial frontend image placeholder |
| `backend_image` | `string` | `"httpd:alpine"`| Initial backend image placeholder |
| `domain_name` | `string` | `"fixmycity.example.com"` | Root domain name for Route 53 DNS records |
| `route53_create_zone` | `bool` | `true` | Create a new Route 53 hosted zone (or use `route53_existing_zone_id`) |
| `route53_existing_zone_id` | `string` | `""` | Existing Route 53 hosted zone ID when `route53_create_zone = false` |

---

## Deployment Instructions

Execute the following exact commands to validate, plan, and deploy the infrastructure:

```bash
# 1. Navigate to the dev environment
cd terraform/environments/dev

# 2. Copy the sample variable configuration file
cp terraform.tfvars.example terraform.tfvars

# 3. Edit terraform.tfvars and set your required alert_email:
#    alert_email = "your-email@example.com"
#    bucket_suffix = "-yourname"  # recommended to prevent S3 naming collisions

# 4. Initialize Terraform modules and providers
terraform init

# 5. Review the execution plan
terraform plan

# 6. Apply the configuration (Do NOT run in an automated pipeline without verification)
terraform apply
```

---

## Post-Deployment Actions

1. **Confirm SNS Email Subscriptions**:
   Amazon SNS sends a confirmation email to `var.alert_email` for each topic (`ops-alerts` and `app-events`). **You must click the "Confirm subscription" link in both emails** to receive CloudWatch metric alarms.
2. **Push Container Images to ECR**:
   Use the outputs `ecr_frontend_url` and `ecr_backend_url` to tag and push the application Docker images, then update `frontend_image` and `backend_image` in `terraform.tfvars` and re-apply.

---

## Session Behavior ("After the Lab Session Restarts")

AWS Learner Lab sessions run for a limited duration (typically 4 hours). When a session expires and you restart the lab:
- **Stopped Instances**: The EC2 container host instances and the RDS instance are automatically stopped by AWS to conserve credits.
- **Verification**: In the AWS Console, check EC2 and RDS instances; if stopped, start them manually or trigger an ASG refresh.
- **State Idempotency**: The Terraform state remains completely valid across session restarts. Running `terraform apply` after restarting the session is safe and idempotent because all SSM parameters use `overwrite = true` and all resources use deterministic identifiers.

---

## Cost Management and Teardown

AWS Learner Labs provide a strict budget (\$100 credits). To prevent exhausting credits:

### Key Hourly Cost Drivers
1. **NAT Gateway**: Fixed hourly fee (~$0.045/hr) plus data processing. (Single NAT Gateway deployed to minimize cost).
2. **Application Load Balancer**: Fixed hourly fee (~$0.0225/hr) plus LCU charges.
3. **EC2 Instances & RDS**: 2x `t3.medium` nodes and 1x `db.t3.micro` instance.

### Teardown Procedure
When finished with the lab session, tear down all resources:

> [!IMPORTANT]
> **Empty S3 Buckets First**: Because CloudFormation stacks manage the S3 buckets and do not support `force_destroy`, you **must empty all objects and versions** from both `media` and `archives` buckets before running destroy.

```bash
# 1. Empty both S3 buckets using AWS CLI
aws s3 rm s3://$(terraform output -raw media_bucket) --recursive
aws s3 rm s3://$(terraform output -raw archives_bucket) --recursive

# 2. Destroy all Terraform managed resources
terraform destroy
```
