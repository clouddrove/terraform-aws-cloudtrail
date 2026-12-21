#Module      : LABEL
#Description : Terraform label module variables.
variable "name" {
  type        = string
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "repository" {
  type        = string
  default     = "https://github.com/clouddrove/terraform-aws-cloudtrail"
  description = "Terraform current module repo"
}

variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
  default     = {}
}

variable "environment" {
  type        = string
  default     = ""
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "label_order" {
  type        = list(any)
  default     = ["name", "environment"]
  description = "Label order, e.g. `name`,`application`."
}

variable "attributes" {
  type        = list(string)
  default     = []
  description = "Additional attributes (e.g. `1`)."
}

variable "managedby" {
  type        = string
  default     = "hello@clouddrove.com"
  description = "ManagedBy, eg 'CloudDrove'."
}

variable "extra_tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags (e.g. map(`CostCenter`,`platform`))."
}

#Module      : CLOUDTRAIL
#Description : Terraform CloudTrail module variables.
variable "enabled_cloudtrail" {
  type        = bool
  default     = true
  description = "If true, deploy the resources for the module."
}

variable "enable_cloudwatch" {
  type        = bool
  default     = true
  description = "If true, deploy the resources for cloudwatch in the module."
}

variable "kms_enabled" {
  type        = bool
  default     = false
  description = "If true, deploy a KMS key in the module when `kms_key_id` is not provided."
}

variable "kms_key_id" {
  type        = string
  default     = null
  description = "Optional existing KMS key ID or ARN to encrypt CloudTrail logs and CloudWatch Log Group. Takes precedence over `kms_enabled`."
}

variable "enable_log_file_validation" {
  type        = bool
  default     = true
  description = "Specifies whether log file integrity validation is enabled. Creates signed digest for validated contents of logs."
}

variable "include_global_service_events" {
  type        = bool
  default     = true
  description = "Specifies whether the trail is publishing events from global services such as IAM to the log files."
}

variable "enable_logging" {
  type        = bool
  default     = true
  description = "Enable logging for the trail."
}

variable "s3_bucket_name" {
  type        = string
  default     = ""
  description = "S3 bucket name for CloudTrail log."

  validation {
    condition     = !var.enabled_cloudtrail || length(trimspace(var.s3_bucket_name)) > 0
    error_message = "s3_bucket_name must be a non-empty string when enabled_cloudtrail is true."
  }
}

variable "s3_key_prefix" {
  type        = string
  default     = ""
  description = "(Optional) S3 key prefix that follows the name of the bucket you have designated for log file delivery."
}

variable "cloud_watch_logs_role_arn" {
  type        = string
  default     = ""
  description = "Specifies the role for the CloudWatch Logs endpoint to assume to write to a user’s log group. If omitted when `enable_cloudwatch` is true, the module-created role is used."
}

variable "cloud_watch_logs_group_arn" {
  type        = string
  default     = ""
  description = "Specifies a log group name using an Amazon Resource Name (ARN), that represents the log group to which CloudTrail logs will be delivered. If omitted when `enable_cloudwatch` is true, the module-created log group is used."
}

variable "event_selector" {
  type        = bool
  default     = true
  description = "Specifies an event selector for enabling data event logging. Ignored if `event_selectors` or `advanced_event_selector` is provided."
}

variable "read_write_type" {
  type        = string
  default     = "All"
  description = "Specify if you want your trail to log read-only events, write-only events, or all. By default, the value is All."

  validation {
    condition     = contains(["All", "ReadOnly", "WriteOnly"], var.read_write_type)
    error_message = "read_write_type must be one of: All, ReadOnly, WriteOnly."
  }
}

variable "include_management_events" {
  type        = bool
  default     = true
  description = "Specify if you want your event selector to include management events for your trail."
}

variable "exclude_management_event_sources" {
  type        = list(string)
  default     = []
  description = "A set of event sources to exclude from management event logging (e.g., `[\"kms.amazonaws.com\", \"rdsdata.amazonaws.com\"]`). Only valid when `include_management_events` is true."
}

variable "event_selector_data_resource" {
  type        = bool
  default     = false
  description = "Specifies logging data events."
}

variable "data_resource_type" {
  type        = string
  default     = "AWS::S3::Object"
  description = "The resource type in which you want to log data events (e.g., `AWS::S3::Object`, `AWS::Lambda::Function`, `AWS::DynamoDB::Table`)."
}

variable "data_resource_values" {
  type        = list(string)
  default     = []
  description = "List of data resource ARN values for event selector data event logging."
}

variable "event_selectors" {
  type = list(object({
    read_write_type                  = optional(string, "All")
    include_management_events        = optional(bool, true)
    exclude_management_event_sources = optional(list(string), [])
    data_resource = optional(list(object({
      type   = string
      values = list(string)
    })), [])
  }))
  default     = []
  description = "List of event_selector configurations for fine-grained multi-selector logging. Overrides legacy single `event_selector` variables when non-empty; mutually exclusive with `advanced_event_selector`."
}

variable "advanced_event_selector" {
  type = list(object({
    name = optional(string)
    field_selector = list(object({
      field           = string
      equals          = optional(list(string))
      not_equals      = optional(list(string))
      starts_with     = optional(list(string))
      not_starts_with = optional(list(string))
      ends_with       = optional(list(string))
      not_ends_with   = optional(list(string))
    }))
  }))
  default     = []
  description = "List of advanced_event_selector blocks for Management, Data, and NetworkActivity events. Mutually exclusive with `event_selector` / `event_selectors`."
}

variable "is_organization_trail" {
  type        = bool
  default     = false
  description = "The trail is an AWS Organizations trail."
}

variable "sns_topic_name" {
  type        = string
  default     = null
  description = "Specifies the name of the Amazon SNS topic defined for notification of log file delivery."
}

variable "key_deletion_window_in_days" {
  description = "Duration in days after which the key is deleted after destruction of the resource, must be 7-30 days. Default 30 days."
  default     = 30
  type        = number

  validation {
    condition     = var.key_deletion_window_in_days >= 7 && var.key_deletion_window_in_days <= 30
    error_message = "key_deletion_window_in_days must be between 7 and 30."
  }
}

variable "log_retention_days" {
  description = "Number of days to keep AWS logs around in specific log group."
  default     = 90
  type        = number
}

variable "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch Log Group that receives CloudTrail events."
  default     = "cloudtrail-events"
  type        = string
}

variable "cloudwatch_log_group_class" {
  description = "Specified the log class of the log group. Possible values are: `STANDARD` or `INFREQUENT_ACCESS`."
  default     = "STANDARD"
  type        = string

  validation {
    condition     = contains(["STANDARD", "INFREQUENT_ACCESS"], var.cloudwatch_log_group_class)
    error_message = "cloudwatch_log_group_class must be either STANDARD or INFREQUENT_ACCESS."
  }
}

variable "cloudwatch_log_group_skip_destroy" {
  description = "Set to true if you do not wish the log group (and any logs it may contain) to be deleted at destroy time."
  default     = false
  type        = bool
}

variable "iam_role_name" {
  description = "Name for the CloudTrail IAM role."
  default     = "cloudtrail-cloudwatch-logs-role"
  type        = string
}

variable "iam_policy_name" {
  description = "Optional name for the CloudTrail CloudWatch Logs IAM policy. Defaults to `<labels.id>-cloudwatch-logs-policy`."
  default     = null
  type        = string
}

variable "insight_selector" {
  type = list(object({
    insight_type = string
  }))

  description = "Specifies an insight selector for type of insights to log on a trail (`ApiCallRateInsight`, `ApiErrorRateInsight`)."
  default     = []

  validation {
    condition     = alltrue([for s in var.insight_selector : contains(["ApiCallRateInsight", "ApiErrorRateInsight"], s.insight_type)])
    error_message = "insight_type must be one of: ApiCallRateInsight, ApiErrorRateInsight."
  }
}

variable "is_multi_region_trail" {
  type        = bool
  default     = false
  description = "Specifies whether the trail is created in the current region or in all regions."
}

#Module      : CLOUDTRAIL LAKE (EVENT DATA STORE)
#Description : Variables for optional CloudTrail Lake Event Data Store.
variable "enable_event_data_store" {
  type        = bool
  default     = false
  description = "If true, create a CloudTrail Lake Event Data Store."
}

variable "event_data_store_name" {
  type        = string
  default     = null
  description = "Name of the CloudTrail Lake Event Data Store. Defaults to `<labels.id>-eds`."
}

variable "event_data_store_multi_region_enabled" {
  type        = bool
  default     = true
  description = "Whether the Event Data Store includes events from all regions."
}

variable "event_data_store_organization_enabled" {
  type        = bool
  default     = false
  description = "Whether the Event Data Store collects events logged for an organization in AWS Organizations."
}

variable "event_data_store_retention_period" {
  type        = number
  default     = 2555
  description = "Retention period of the Event Data Store in days (7 to 2555)."

  validation {
    condition     = var.event_data_store_retention_period >= 7 && var.event_data_store_retention_period <= 2555
    error_message = "event_data_store_retention_period must be between 7 and 2555 days."
  }
}

variable "event_data_store_termination_protection_enabled" {
  type        = bool
  default     = true
  description = "Whether termination protection is enabled for the Event Data Store."
}

variable "event_data_store_billing_mode" {
  type        = string
  default     = "EXTENDABLE_RETENTION_PRICING"
  description = "Billing mode for the Event Data Store (`EXTENDABLE_RETENTION_PRICING` or `FIXED_RETENTION_PRICING`)."

  validation {
    condition     = contains(["EXTENDABLE_RETENTION_PRICING", "FIXED_RETENTION_PRICING"], var.event_data_store_billing_mode)
    error_message = "event_data_store_billing_mode must be EXTENDABLE_RETENTION_PRICING or FIXED_RETENTION_PRICING."
  }
}

variable "event_data_store_kms_key_id" {
  type        = string
  default     = null
  description = "Optional KMS key ID or ARN to encrypt the CloudTrail Lake Event Data Store."
}

variable "event_data_store_advanced_event_selector" {
  type = list(object({
    name = optional(string)
    field_selector = list(object({
      field           = string
      equals          = optional(list(string))
      not_equals      = optional(list(string))
      starts_with     = optional(list(string))
      not_starts_with = optional(list(string))
      ends_with       = optional(list(string))
      not_ends_with   = optional(list(string))
    }))
  }))
  default     = []
  description = "Advanced event selectors for the CloudTrail Lake Event Data Store."
}

#Module      : CLOUDTRAIL DELEGATED ADMIN
#Description : Variables for optional AWS Organizations delegated administrator.
variable "delegated_admin_account_id" {
  type        = string
  default     = null
  description = "Optional AWS Organizations member account ID to register as the CloudTrail delegated administrator."
}
