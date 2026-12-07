# Storage Module (`modules/storage`)

## Overview

The **Storage Module** manages persistent object storage for FixMyCity across two Amazon S3 buckets:
1. **Media Bucket (`fixmycity-dev-media`)**: Stores citizen-uploaded images and documents associated with reported civic issues.
2. **Archives Bucket (`fixmycity-dev-archives`)**: Stores Application Load Balancer access logs and exported CloudWatch application logs.

## Learner Lab Architecture & Workarounds

> [!IMPORTANT]
> **CloudFormation S3 Bucket Provisioning**:
> The AWS Learner Lab SCP explicitly denies `s3:GetBucketObjectLockConfiguration`. The native Terraform `aws_s3_bucket` resource invokes this API during state read operations, triggering an unauthorized access error. To circumvent this, both buckets are provisioned via `aws_cloudformation_stack` (`AWS::S3::Bucket`) assuming the ambient `LabRole`.

- **CORS Configuration & Circular Dependency**:
  - The Media bucket configures CORS for `PUT`, `GET`, and `HEAD` requests to allow pre-signed URL uploads directly from client browsers.
  - Allowed origins default to `["*"]` to break the architectural circular dependency: ALB/CDN domain names do not exist prior to bucket creation.
- **Media Public Read**:
  - Controlled by `var.media_public_read`. When `true`, `block_public_policy` and `restrict_public_buckets` are disabled on the Media bucket to allow an `s3:GetObject` bucket policy scoped strictly to `/media/*`. ACL blocks remain enabled.
- **Archives Bucket Security**:
  - Stays strictly private (`BlockPublicAccess` = all true).
  - Includes a 30-day expiration lifecycle rule (`rule.filter {}` compliant with AWS provider v5).
  - Bucket policy permits ALB access log delivery via `data.aws_elb_service_account` and CloudWatch Logs export via `logs.us-east-1.amazonaws.com`.
- **Teardown Notice**:
  - CloudFormation does not support `force_destroy`. All objects in both buckets must be emptied manually (e.g. `aws s3 rm s3://<bucket> --recursive`) prior to running `terraform destroy`.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_cloudformation_stack.media_bucket` | Resource | CloudFormation stack provisioning the Media bucket |
| `aws_cloudformation_stack.archives_bucket` | Resource | CloudFormation stack provisioning the Archives bucket |
| `aws_s3_bucket_cors_configuration.media` | Resource | CORS policy for pre-signed direct browser uploads |
| `aws_s3_bucket_public_access_block.media` | Resource | Public access settings for Media bucket |
| `aws_s3_bucket_policy.media[0]` | Resource | Scoped public read policy for `/media/*` |
| `aws_s3_bucket_public_access_block.archives` | Resource | Strict BlockPublicAccess on Archives bucket |
| `aws_s3_bucket_lifecycle_configuration.archives` | Resource | 30-day log expiration lifecycle rule |
| `aws_s3_bucket_policy.archives` | Resource | Permissions for ALB access logs and CloudWatch exports |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `bucket_suffix` | `string` | `""` | no | Optional suffix to prevent global S3 bucket name collisions |
| `cors_allowed_origins` | `list(string)` | `["*"]` | no | Allowed CORS origins for media uploads |
| `media_public_read` | `bool` | `false` | no | Enables public read access on media path prefix |
| `media_path_pattern` | `string` | `"/media/*"` | no | Media prefix pattern for policy scoping |

## Outputs

| Name | Description |
|:---|:---|
| `media_bucket_name` | The name of the media S3 bucket |
| `media_bucket_arn` | The ARN of the media S3 bucket |
| `media_bucket_regional_domain_name` | Regional domain name (`<bucket>.s3.<region>.amazonaws.com`) |
| `archives_bucket_name` | The name of the archives S3 bucket |
| `archives_bucket_arn` | The ARN of the archives S3 bucket |
| `archives_bucket_regional_domain_name`| Regional domain name of archives bucket |
| `archives_bucket_policy_dependency` | Explicit token ensuring archives bucket policy is applied before ALB logging |

## Usage Example

```hcl
module "storage" {
  source = "../../modules/storage"

  project_name         = "fixmycity"
  environment          = "dev"
  bucket_suffix        = ""
  cors_allowed_origins = ["*"]
  media_public_read    = true
  media_path_pattern   = "/media/*"
}
```
