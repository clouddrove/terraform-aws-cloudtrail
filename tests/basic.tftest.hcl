mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
  mock_resource "aws_iam_policy" {
    defaults = {
      arn = "arn:aws:iam::123456789012:policy/test-policy"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/test-role"
    }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:us-east-1:123456789012:log-group:cloudtrail-events"
    }
  }
  mock_resource "aws_kms_key" {
    defaults = {
      arn    = "arn:aws:kms:us-east-1:123456789012:key/12345678-1234-1234-1234-123456789012"
      key_id = "12345678-1234-1234-1234-123456789012"
    }
  }
}

variables {
  name           = "test-cloudtrail"
  environment    = "test"
  s3_bucket_name = "test-cloudtrail-logs-bucket"
}

run "validate_default_cloudwatch_wiring" {
  command = apply

  assert {
    condition     = aws_cloudtrail.default[0].cloud_watch_logs_role_arn != null
    error_message = "cloud_watch_logs_role_arn should be wired when enable_cloudwatch is true"
  }

  assert {
    condition     = aws_cloudtrail.default[0].cloud_watch_logs_group_arn != null
    error_message = "cloud_watch_logs_group_arn should be wired when enable_cloudwatch is true"
  }
}

run "validate_kms_and_advanced_selectors" {
  command = apply

  variables {
    kms_enabled           = true
    is_multi_region_trail = true
    advanced_event_selector = [
      {
        name = "Log network activity events"
        field_selector = [
          {
            field  = "eventCategory"
            equals = ["NetworkActivity"]
          }
        ]
      }
    ]
    insight_selector = [
      {
        insight_type = "ApiCallRateInsight"
      }
    ]
  }

  assert {
    condition     = length(aws_kms_key.cloudtrail) == 1 && length(aws_kms_alias.cloudtrail) == 1
    error_message = "KMS key and alias should be created when kms_enabled is true"
  }

  assert {
    condition     = length(aws_cloudtrail.default[0].event_selector) == 0 && length(aws_cloudtrail.default[0].advanced_event_selector) == 1
    error_message = "advanced_event_selector should be used without conflicting event_selector"
  }
}

run "validate_event_data_store_and_delegated_admin" {
  command = apply

  variables {
    enable_event_data_store    = true
    delegated_admin_account_id = "123456789012"
  }

  assert {
    condition     = length(aws_cloudtrail_event_data_store.default) == 1
    error_message = "CloudTrail Lake Event Data Store should be created when enable_event_data_store is true"
  }

  assert {
    condition     = length(aws_cloudtrail_organization_delegated_admin_account.default) == 1
    error_message = "Delegated admin account should be created when delegated_admin_account_id is set"
  }
}
