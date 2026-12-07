# Database Module (`modules/database`)

## Overview

The **Database Module** provisions a managed relational database tier for FixMyCity using Amazon RDS MySQL 8.0, and securely exports its connection credentials to AWS Systems Manager (SSM) Parameter Store.

## Architecture & Configuration

- **Engine & Version**: MySQL `8.0` on `gp3` SSD storage (20 GiB allocated).
- **Subnet Placement**: `aws_db_subnet_group` spanning the two isolated private database subnets across AZs.
- **Security Group**: Tied strictly to `fixmycity-sg-database` (port 3306 accessible exclusively from backend tasks).
- **Credential Generation**: Strong random password generated via Terraform's `random_password` provider with special characters filtered (`!#$%&*()-_=+[]{}<>:?`) to exclude characters incompatible with RDS MySQL (`/`, `@`, `"`, `'`, space, `\`).

## Learner Lab Considerations

- **Single-AZ & Sizing**: Uses `db.t3.micro` (or `db.t3.medium`) Single-AZ to prevent credit exhaustion.
- **Zero IAM Role Creation**: `monitoring_interval = 0` disables Enhanced Monitoring, avoiding the `iam:CreateRole` prohibition in Learner Lab.
- **Fast Teardown & Resets**: `skip_final_snapshot = true`, `backup_retention_period = 0`, and `deletion_protection = false`.
- **SSM Parameter Idempotency**: All 5 parameters (`username`, `password`, `host`, `port`, `name`) explicitly set `overwrite = true`. Partial deployments or lab session restarts leave orphaned parameters in SSM; `overwrite = true` prevents `ParameterAlreadyExists` errors on subsequent applies.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_db_subnet_group.main` | Resource | DB subnet group spanning private DB subnets |
| `random_password.db_password` | Resource | 16-character secure database password |
| `aws_db_instance.main` | Resource | Amazon RDS MySQL 8.0 Single-AZ instance |
| `aws_ssm_parameter.db_username` | Resource | Master username (`SecureString`, `overwrite=true`) |
| `aws_ssm_parameter.db_password` | Resource | Master password (`SecureString`, `overwrite=true`) |
| `aws_ssm_parameter.db_host` | Resource | Database host address (`String`, `overwrite=true`) |
| `aws_ssm_parameter.db_port` | Resource | Database port 3306 (`String`, `overwrite=true`) |
| `aws_ssm_parameter.db_name` | Resource | Database name (`String`, `overwrite=true`) |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `db_subnet_ids` | `list(string)` | - | yes | Database private subnet IDs |
| `database_security_group_id` | `string` | - | yes | Security group ID for RDS instance |
| `db_instance_class` | `string` | `"db.t3.micro"` | no | Compute class for RDS instance |
| `allocated_storage` | `number` | `20` | no | Storage allocation in GiB (gp3) |
| `database_name` | `string` | `"fixmycity"` | no | Name of default database |
| `master_username` | `string` | `"admin"` | no | Master administrator username |

## Outputs

| Name | Description |
|:---|:---|
| `db_instance_id` | RDS instance identifier (used in CloudWatch metric alarms) |
| `db_endpoint` | Connection endpoint string (`host:port`) |
| `db_host` | Host address of the database |
| `db_port` | Connection port number |
| `db_name` | Database name |
| `ssm_parameter_arns` | Map of SSM parameter ARNs for database secrets injection |
| `ssm_prefix` | Parameter Store hierarchy prefix (`/${project_name}/${environment}/db`) |

## Usage Example

```hcl
module "database" {
  source = "../../modules/database"

  project_name               = "fixmycity"
  environment                = "dev"
  db_subnet_ids              = module.networking.db_subnet_ids
  database_security_group_id = module.security.database_security_group_id
  db_instance_class          = "db.t3.micro"
}
```
