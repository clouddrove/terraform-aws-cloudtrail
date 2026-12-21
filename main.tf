# Managed By : CloudDrove
# Description : This Script is used to create CloudTrail.
# Copyright @ CloudDrove. All Right Reserved.

#Module      : Labels
#Description : This terraform module is designed to generate consistent label names and tags
#              for resources. You can use terraform-labels to implement a strict naming
#              convention.
module "labels" {
  source  = "clouddrove/labels/aws"
  version = "1.3.1"

  name        = var.name
  repository  = var.repository
  environment = var.environment
  managedby   = var.managedby
  attributes  = var.attributes
  label_order = var.label_order
  extra_tags  = merge(var.tags, var.extra_tags)
}

locals {
  create_cloudwatch = var.enable_cloudwatch && var.enabled_cloudtrail
  create_kms        = var.kms_enabled && var.enabled_cloudtrail && (var.kms_key_id == null || var.kms_key_id == "")

  kms_key_id = var.kms_key_id != null && var.kms_key_id != "" ? var.kms_key_id : (
    local.create_kms ? aws_kms_key.cloudtrail[0].arn : null
  )

  cloud_watch_logs_role_arn = var.cloud_watch_logs_role_arn != "" ? var.cloud_watch_logs_role_arn : (
    local.create_cloudwatch ? aws_iam_role.cloudtrail_cloudwatch_role[0].arn : null
  )

  cloud_watch_logs_group_arn = var.cloud_watch_logs_group_arn != "" ? (
    endswith(var.cloud_watch_logs_group_arn, ":*") ? var.cloud_watch_logs_group_arn : format("%s:*", var.cloud_watch_logs_group_arn)
    ) : (
    local.create_cloudwatch ? format("%s:*", aws_cloudwatch_log_group.cloudtrail[0].arn) : null
  )

  use_advanced_selectors = length(var.advanced_event_selector) > 0
  use_multi_selectors    = !local.use_advanced_selectors && length(var.event_selectors) > 0
  use_legacy_selector    = !local.use_advanced_selectors && !local.use_multi_selectors && var.event_selector
}

#Module      : CLOUDTRAIL
#Description : Terraform module to provision an AWS CloudTrail with encrypted S3 bucket.
#              This bucket is used to store CloudTrail logs.
resource "aws_cloudtrail" "default" {
  count = var.enabled_cloudtrail ? 1 : 0

  name                          = module.labels.id
  enable_logging                = var.enable_logging
  s3_bucket_name                = var.s3_bucket_name
  s3_key_prefix                 = var.s3_key_prefix != "" ? var.s3_key_prefix : null
  enable_log_file_validation    = var.enable_log_file_validation
  is_multi_region_trail         = var.is_multi_region_trail
  include_global_service_events = var.include_global_service_events
  cloud_watch_logs_role_arn     = local.cloud_watch_logs_role_arn
  cloud_watch_logs_group_arn    = local.cloud_watch_logs_group_arn
  kms_key_id                    = local.kms_key_id
  is_organization_trail         = var.is_organization_trail
  tags                          = module.labels.tags
  sns_topic_name                = var.sns_topic_name

  dynamic "event_selector" {
    for_each = local.use_legacy_selector ? [true] : []
    content {
      read_write_type                  = var.read_write_type
      include_management_events        = var.include_management_events
      exclude_management_event_sources = var.include_management_events && length(var.exclude_management_event_sources) > 0 ? var.exclude_management_event_sources : null

      dynamic "data_resource" {
        for_each = var.event_selector_data_resource ? [true] : []
        content {
          type   = var.data_resource_type
          values = var.data_resource_values
        }
      }
    }
  }

  dynamic "event_selector" {
    for_each = local.use_multi_selectors ? var.event_selectors : []
    content {
      read_write_type                  = event_selector.value.read_write_type
      include_management_events        = event_selector.value.include_management_events
      exclude_management_event_sources = event_selector.value.include_management_events && length(event_selector.value.exclude_management_event_sources) > 0 ? event_selector.value.exclude_management_event_sources : null

      dynamic "data_resource" {
        for_each = event_selector.value.data_resource
        content {
          type   = data_resource.value.type
          values = data_resource.value.values
        }
      }
    }
  }

  dynamic "advanced_event_selector" {
    for_each = var.advanced_event_selector
    content {
      name = advanced_event_selector.value.name

      dynamic "field_selector" {
        for_each = advanced_event_selector.value.field_selector
        content {
          field           = field_selector.value.field
          equals          = field_selector.value.equals
          not_equals      = field_selector.value.not_equals
          starts_with     = field_selector.value.starts_with
          not_starts_with = field_selector.value.not_starts_with
          ends_with       = field_selector.value.ends_with
          not_ends_with   = field_selector.value.not_ends_with
        }
      }
    }
  }

  dynamic "insight_selector" {
    for_each = var.insight_selector
    content {
      insight_type = insight_selector.value.insight_type
    }
  }

  depends_on = [
    aws_kms_key.cloudtrail,
    aws_cloudwatch_log_group.cloudtrail,
    aws_iam_role_policy_attachment.main,
  ]
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_iam_policy_document" "cloudtrail_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }
}

# This role is used by CloudTrail to send logs to CloudWatch.
resource "aws_iam_role" "cloudtrail_cloudwatch_role" {
  count              = local.create_cloudwatch ? 1 : 0
  name               = var.iam_role_name
  assume_role_policy = data.aws_iam_policy_document.cloudtrail_assume_role.json
  tags               = module.labels.tags
}

resource "aws_cloudwatch_log_group" "cloudtrail" {
  count             = local.create_cloudwatch ? 1 : 0
  name              = var.cloudwatch_log_group_name
  retention_in_days = var.log_retention_days
  log_group_class   = var.cloudwatch_log_group_class
  skip_destroy      = var.cloudwatch_log_group_skip_destroy
  kms_key_id        = local.kms_key_id
  tags              = module.labels.tags

  depends_on = [aws_kms_key.cloudtrail]
}

data "aws_iam_policy_document" "cloudtrail_cloudwatch_logs" {
  count = local.create_cloudwatch ? 1 : 0

  statement {
    sid    = "WriteCloudWatchLogs"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]

    #tfsec:ignore:aws-iam-no-policy-wildcards
    resources = ["${aws_cloudwatch_log_group.cloudtrail[0].arn}:*"]
  }
}

resource "aws_iam_policy" "cloudtrail_cloudwatch_logs" {
  count  = local.create_cloudwatch ? 1 : 0
  name   = coalesce(var.iam_policy_name, "${module.labels.id}-cloudwatch-logs-policy")
  policy = data.aws_iam_policy_document.cloudtrail_cloudwatch_logs[0].json
  tags   = module.labels.tags
}

resource "aws_iam_role_policy_attachment" "main" {
  count      = local.create_cloudwatch ? 1 : 0
  role       = aws_iam_role.cloudtrail_cloudwatch_role[0].name
  policy_arn = aws_iam_policy.cloudtrail_cloudwatch_logs[0].arn
}

## Supports single account and organization CloudTrail encryption.
resource "aws_kms_key" "cloudtrail" {
  count                   = local.create_kms ? 1 : 0
  description             = "A KMS key used to encrypt CloudTrail log files stored in S3 and CloudWatch Logs."
  deletion_window_in_days = var.key_deletion_window_in_days
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.kms.json
  tags                    = module.labels.tags
}

resource "aws_kms_alias" "cloudtrail" {
  count         = local.create_kms ? 1 : 0
  name          = "alias/${module.labels.id}"
  target_key_id = aws_kms_key.cloudtrail[0].key_id
}

data "aws_iam_policy_document" "kms" {
  version = "2012-10-17"

  statement {
    sid    = "Enable IAM User Permissions"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  statement {
    sid    = "Allow CloudTrail to encrypt logs"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["kms:GenerateDataKey*"]
    resources = ["*"]
    condition {
      test     = "StringLike"
      variable = "kms:EncryptionContext:aws:cloudtrail:arn"
      values   = ["arn:${data.aws_partition.current.partition}:cloudtrail:*:${data.aws_caller_identity.current.account_id}:trail/*"]
    }
  }

  statement {
    sid    = "Allow CloudTrail to describe key"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["kms:DescribeKey"]
    resources = ["*"]
  }

  statement {
    sid    = "Allow principals in the account to decrypt log files"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
    actions = [
      "kms:Decrypt",
      "kms:ReEncryptFrom"
    ]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "kms:CallerAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
    condition {
      test     = "StringLike"
      variable = "kms:EncryptionContext:aws:cloudtrail:arn"
      values   = ["arn:${data.aws_partition.current.partition}:cloudtrail:*:${data.aws_caller_identity.current.account_id}:trail/*"]
    }
  }

  statement {
    sid    = "Allow CloudWatch Logs to use the key"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*"
    ]
    resources = ["*"]
    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:*"]
    }
  }
}

#Module      : CLOUDTRAIL LAKE (EVENT DATA STORE)
#Description : Optional CloudTrail Lake Event Data Store for SQL-based event querying.
resource "aws_cloudtrail_event_data_store" "default" {
  count = var.enable_event_data_store ? 1 : 0

  name                           = coalesce(var.event_data_store_name, "${module.labels.id}-eds")
  multi_region_enabled           = var.event_data_store_multi_region_enabled
  organization_enabled           = var.event_data_store_organization_enabled
  retention_period               = var.event_data_store_retention_period
  termination_protection_enabled = var.event_data_store_termination_protection_enabled
  billing_mode                   = var.event_data_store_billing_mode
  kms_key_id                     = var.event_data_store_kms_key_id
  tags                           = module.labels.tags

  dynamic "advanced_event_selector" {
    for_each = var.event_data_store_advanced_event_selector
    content {
      name = advanced_event_selector.value.name

      dynamic "field_selector" {
        for_each = advanced_event_selector.value.field_selector
        content {
          field           = field_selector.value.field
          equals          = field_selector.value.equals
          not_equals      = field_selector.value.not_equals
          starts_with     = field_selector.value.starts_with
          not_starts_with = field_selector.value.not_starts_with
          ends_with       = field_selector.value.ends_with
          not_ends_with   = field_selector.value.not_ends_with
        }
      }
    }
  }
}

#Module      : CLOUDTRAIL DELEGATED ADMIN
#Description : Optional AWS Organizations delegated administrator for CloudTrail.
resource "aws_cloudtrail_organization_delegated_admin_account" "default" {
  count = var.delegated_admin_account_id != null && var.delegated_admin_account_id != "" ? 1 : 0

  account_id = var.delegated_admin_account_id
}
