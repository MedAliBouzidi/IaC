# Notifications Module (`modules/notifications`)

## Overview

The **Notifications Module** provisions the Amazon SQS messaging infrastructure and SSM Parameter Store entries required for FixMyCity's in-app and Web Push notifications feature.

## Architecture

```text
Backend / Producers ──▶ SQS Standard Queue (fixmycity-dev-notifications)
                             │  (long poll 20s, visibility 60s, retention 4d)
                             │  (after 5 failed receives)
                             ▼
                        SQS Dead-Letter Queue (fixmycity-dev-notifications-dlq)
                                (retention 14d)
```

## Resources Created

| Name | Type | Description |
|:---|:---|:---|
| `aws_sqs_queue.notifications_dlq` | Resource | Dead-Letter Queue with 14-day retention (`1209600`s) |
| `aws_sqs_queue.notifications` | Resource | Standard SQS queue with 20s long polling, 60s visibility timeout, 4-day retention (`345600`s), and DLQ redrive (`maxReceiveCount = 5`) |
| `aws_ssm_parameter.sqs_queue_url` | Resource | SSM String parameter storing the main SQS queue URL (`overwrite = true`) |
| `aws_ssm_parameter.vapid_public_key` | Resource | SSM String parameter storing the Web Push VAPID public key (`overwrite = true`) |
| `aws_ssm_parameter.vapid_private_key` | Resource | SSM SecureString parameter storing the Web Push VAPID private key (`overwrite = true`) |

## Inputs

| Name | Type | Default | Required | Description |
|:---|:---|:---|:---:|:---|
| `project_name` | `string` | - | yes | Project identifier prefix |
| `environment` | `string` | - | yes | Target deployment environment |
| `vapid_public_key` | `string` (sensitive) | - | yes | Web Push VAPID public key |
| `vapid_private_key` | `string` (sensitive) | - | yes | Web Push VAPID private key |

## Outputs

| Name | Description |
|:---|:---|
| `sqs_queue_url` | URL of the main SQS notifications queue |
| `sqs_queue_arn` | ARN of the main SQS notifications queue |
| `sqs_dlq_url` | URL of the SQS notifications Dead-Letter Queue |
| `sqs_dlq_arn` | ARN of the SQS notifications Dead-Letter Queue |
| `ssm_prefix` | SSM Parameter Store prefix (`/fixmycity/dev/notifications`) |
| `ssm_parameter_arns` | Map of SSM parameter ARNs (`sqs_queue_url`, `vapid_public_key`, `vapid_private_key`) |
