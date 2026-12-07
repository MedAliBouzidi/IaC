# ECR Module (`modules/ecr`)

## Overview

The **ECR Module** creates two private Amazon Elastic Container Registry (ECR) repositories to host Docker container images for the FixMyCity platform:
- `fixmycity-dev-frontend`: Contains the web client container image.
- `fixmycity-dev-backend`: Contains the REST API backend container image.

## Features

- **Mutable Tagging**: `image_tag_mutability = "MUTABLE"` allows updating common image tags (e.g. `latest`, `dev`) during CI/CD workflows.
- **Security Scanning**: `scan_on_push = true` ensures automated vulnerability scanning upon every container image push.

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_ecr_repository.frontend` | Resource | Container repository for the frontend application |
| `aws_ecr_repository.backend` | Resource | Container repository for the backend API application |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |

## Outputs

| Name | Description |
|:---|:---|
| `frontend_repository_url` | ECR repository URL for pushing frontend images |
| `frontend_repository_arn` | ECR repository ARN for frontend images |
| `backend_repository_url` | ECR repository URL for pushing backend images |
| `backend_repository_arn` | ECR repository ARN for backend images |

## Usage Example

```hcl
module "ecr" {
  source = "../../modules/ecr"

  project_name = "fixmycity"
  environment  = "dev"
}
```

### Pushing Docker Images

```bash
# 1. Authenticate Docker with AWS ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account_id>.dkr.ecr.us-east-1.amazonaws.com

# 2. Build, tag, and push
docker build -t fixmycity-frontend ./frontend
docker tag fixmycity-frontend:latest <frontend_repository_url>:latest
docker push <frontend_repository_url>:latest
```
