variable "project_name" {
  description = "Project name identifier"
  type        = string
}

variable "environment" {
  description = "Target deployment environment"
  type        = string
}

variable "vapid_public_key" {
  description = "Web Push VAPID public key (injected into SSM and ECS tasks; provide via tfvars or TF_VAR_vapid_public_key)"
  type        = string
  sensitive   = true
}

variable "vapid_private_key" {
  description = "Web Push VAPID private key (stored as SSM SecureString and injected into backend ECS task; provide via tfvars or TF_VAR_vapid_private_key)"
  type        = string
  sensitive   = true
}
