provider "aws" {
  region = local.region
}

locals {
  region      = "ca-central-1"
  name        = "bucket-logs"
  environment = "security"
}

module "s3_logs" {
  source  = "clouddrove/s3/aws"
  version = "2.0.2"

  name                    = "${local.name}-bucket-logs"
  environment             = local.environment
  versioning              = true
  acl                     = "log-delivery-write"
  bucket_policy           = true
  aws_iam_policy_document = data.aws_iam_policy_document.default.json
  force_destroy           = true
}

module "cloudtrail" {
  source = "../"

  name                          = "${local.name}-cloudtrail"
  environment                   = local.environment
  s3_bucket_name                = module.s3_logs.id
  is_multi_region_trail         = true
  include_global_service_events = true
  is_organization_trail         = false
  kms_enabled                   = true
  log_retention_days            = 90

  insight_selector = [
    {
      insight_type = "ApiCallRateInsight"
    },
    {
      insight_type = "ApiErrorRateInsight"
    }
  ]

  advanced_event_selector = [
    {
      name = "Log all management events"
      field_selector = [
        {
          field  = "eventCategory"
          equals = ["Management"]
        }
      ]
    },
    {
      name = "Log S3 object write data events"
      field_selector = [
        {
          field  = "eventCategory"
          equals = ["Data"]
        },
        {
          field  = "resources.type"
          equals = ["AWS::S3::Object"]
        },
        {
          field  = "readOnly"
          equals = ["false"]
        }
      ]
    }
  ]
}

data "aws_iam_policy_document" "default" {
  statement {
    sid    = "cloudtrail-logs-get-bucket-acl"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:GetBucketAcl"]
    resources = ["arn:aws:s3:::${module.s3_logs.id}"]
  }

  statement {
    sid    = "cloudtrail-logs-put-object"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:PutObject"]
    resources = ["arn:aws:s3:::${module.s3_logs.id}/AWSLogs/*"]
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }
}
