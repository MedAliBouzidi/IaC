output "media_bucket_name" {
  description = "The name of the media S3 bucket"
  value       = local.media_bucket_name
  depends_on = [
    aws_s3_bucket_public_access_block.media,
    aws_s3_bucket_cors_configuration.media
  ]
}

output "media_bucket_arn" {
  description = "The ARN of the media S3 bucket"
  value       = local.media_bucket_arn
  depends_on = [
    aws_s3_bucket_public_access_block.media,
    aws_s3_bucket_cors_configuration.media
  ]
}

output "media_bucket_regional_domain_name" {
  description = "The regional domain name of the media S3 bucket for CloudFront origin"
  value       = local.media_bucket_regional_domain_name
  depends_on = [
    aws_s3_bucket_public_access_block.media,
    aws_s3_bucket_cors_configuration.media
  ]
}

output "archives_bucket_name" {
  description = "The name of the archives S3 bucket"
  value       = local.archives_bucket_name
  depends_on = [
    aws_s3_bucket_policy.archives
  ]
}

output "archives_bucket_arn" {
  description = "The ARN of the archives S3 bucket"
  value       = local.archives_bucket_arn
  depends_on = [
    aws_s3_bucket_policy.archives
  ]
}

output "archives_bucket_regional_domain_name" {
  description = "The regional domain name of the archives S3 bucket"
  value       = local.archives_bucket_regional_domain_name
  depends_on = [
    aws_s3_bucket_policy.archives
  ]
}

output "archives_bucket_policy_dependency" {
  description = "Explicit dependency token for ALB access logs to ensure archives bucket policy is established"
  value       = aws_s3_bucket_policy.archives.id
}
