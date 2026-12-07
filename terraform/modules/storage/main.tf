locals {
  name                 = "${var.project_name}-${var.environment}"
  media_bucket_name    = "${local.name}-media${var.bucket_suffix}"
  archives_bucket_name = "${local.name}-archives${var.bucket_suffix}"

  media_bucket_arn    = "arn:aws:s3:::${local.media_bucket_name}"
  archives_bucket_arn = "arn:aws:s3:::${local.archives_bucket_name}"

  media_bucket_regional_domain_name    = "${local.media_bucket_name}.s3.${data.aws_region.current.name}.amazonaws.com"
  archives_bucket_regional_domain_name = "${local.archives_bucket_name}.s3.${data.aws_region.current.name}.amazonaws.com"
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}
data "aws_elb_service_account" "main" {}

# Learner Lab constraint: LabRole is the pre-existing IAM role permitted to create stacks and resources
data "aws_iam_role" "lab" {
  name = "LabRole"
}

# ==============================================================================
# S3 Buckets via CloudFormation Stack
# Learner Lab workaround:
# The AWS Learner Lab SCP explicitly denies 's3:GetBucketObjectLockConfiguration'.
# The native Terraform 'aws_s3_bucket' resource always invokes this API during read/refresh,
# resulting in an access denied error. We use 'aws_cloudformation_stack' with AWS::S3::Bucket
# and iam_role_arn = LabRole to provision the buckets safely.
# Note: force_destroy is not supported by CloudFormation; buckets must be emptied before destroy.
# ==============================================================================

resource "aws_cloudformation_stack" "media_bucket" {
  name         = "${local.name}-media-bucket-stack"
  iam_role_arn = data.aws_iam_role.lab.arn

  template_body = jsonencode({
    Resources = {
      MediaBucket = {
        Type = "AWS::S3::Bucket"
        Properties = {
          BucketName = local.media_bucket_name
        }
      }
    }
  })
}

resource "aws_cloudformation_stack" "archives_bucket" {
  name         = "${local.name}-archives-bucket-stack"
  iam_role_arn = data.aws_iam_role.lab.arn

  template_body = jsonencode({
    Resources = {
      ArchivesBucket = {
        Type = "AWS::S3::Bucket"
        Properties = {
          BucketName = local.archives_bucket_name
        }
      }
    }
  })
}

# ==============================================================================
# Media Bucket Configurations (CORS, Public Access Block, Policy)
# ==============================================================================

# CORS Configuration for direct browser uploads via pre-signed URLs
# Note: ALB and CloudFront domains do not exist yet at bucket creation time.
# Setting default origins to ["*"] prevents an architectural dependency cycle.
resource "aws_s3_bucket_cors_configuration" "media" {
  bucket = local.media_bucket_name

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["PUT", "GET", "HEAD"]
    allowed_origins = var.cors_allowed_origins
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }

  depends_on = [aws_cloudformation_stack.media_bucket]
}

# When media_public_read is true (Learner Lab CloudFront public access mode),
# block_public_policy and restrict_public_buckets must be false so the bucket policy is effective.
# ACL blocks remain strictly true.
resource "aws_s3_bucket_public_access_block" "media" {
  bucket = local.media_bucket_name

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = var.media_public_read ? false : true
  restrict_public_buckets = var.media_public_read ? false : true

  depends_on = [aws_cloudformation_stack.media_bucket]
}

# Bucket policy allowing public GET only under media_path_pattern when media_public_read = true
resource "aws_s3_bucket_policy" "media" {
  count  = var.media_public_read ? 1 : 0
  bucket = local.media_bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadMediaPrefixOnly"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${local.media_bucket_arn}/${trimprefix(var.media_path_pattern, "/")}"
      }
    ]
  })

  depends_on = [
    aws_cloudformation_stack.media_bucket,
    aws_s3_bucket_public_access_block.media
  ]
}

# ==============================================================================
# Archives Bucket Configurations (Public Access Block, Lifecycle, Policy)
# ==============================================================================

resource "aws_s3_bucket_public_access_block" "archives" {
  bucket = local.archives_bucket_name

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  depends_on = [aws_cloudformation_stack.archives_bucket]
}

resource "aws_s3_bucket_lifecycle_configuration" "archives" {
  bucket = local.archives_bucket_name

  rule {
    id     = "expire-logs-after-30-days"
    status = "Enabled"

    filter {}

    expiration {
      days = 30
    }
  }

  depends_on = [aws_cloudformation_stack.archives_bucket]
}

# Archives bucket policy: allows ALB access logs and CloudWatch logs export
resource "aws_s3_bucket_policy" "archives" {
  bucket = local.archives_bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowALBAccessLogsDelivery"
        Effect = "Allow"
        Principal = {
          AWS = data.aws_elb_service_account.main.arn
        }
        Action = "s3:PutObject"
        Resource = [
          "${local.archives_bucket_arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*",
          "${local.archives_bucket_arn}/alb/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
        ]
      },
      {
        Sid    = "AllowCloudWatchLogsAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "logs.${data.aws_region.current.name}.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = local.archives_bucket_arn
      },
      {
        Sid    = "AllowCloudWatchLogsExportPutObject"
        Effect = "Allow"
        Principal = {
          Service = "logs.${data.aws_region.current.name}.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${local.archives_bucket_arn}/*"
      }
    ]
  })

  depends_on = [
    aws_cloudformation_stack.archives_bucket,
    aws_s3_bucket_public_access_block.archives
  ]
}
