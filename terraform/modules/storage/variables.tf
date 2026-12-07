variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "bucket_suffix" {
  description = "Optional suffix to prevent global S3 bucket name collisions in AWS Learner Lab"
  type        = string
  default     = ""
}

variable "cors_allowed_origins" {
  description = "Allowed origins for media bucket CORS policy"
  type        = list(string)
  default     = ["*"]
}

variable "media_public_read" {
  description = "Whether to allow public read access on the media prefix for CloudFront public access mode"
  type        = bool
  default     = false
}

variable "media_path_pattern" {
  description = "Path pattern prefix for media assets (e.g. /media/*)"
  type        = string
  default     = "/media/*"
}
