#Module      : CloudTrail
#Description : Terraform module to provision an AWS CloudTrail with encrypted S3 bucket.
#              This bucket is used to store CloudTrail logs.
output "id" {
  value       = join("", aws_cloudtrail.default[*].id)
  description = "The name of the trail."
}

output "home_region" {
  value       = join("", aws_cloudtrail.default[*].home_region)
  description = "The region in which the trail was created."
}

output "arn" {
  value       = join("", aws_cloudtrail.default[*].arn)
  description = "The Amazon Resource Name of the trail."
}

output "tags" {
  value       = module.labels.tags
  description = "A mapping of tags to assign to the resource."
}

output "kms_key_id" {
  value       = join("", aws_kms_key.cloudtrail[*].key_id)
  description = "The globally unique identifier for the module-created KMS key."
}

output "kms_key_arn" {
  value       = join("", aws_kms_key.cloudtrail[*].arn)
  description = "The Amazon Resource Name (ARN) of the module-created KMS key."
}

output "kms_alias_arn" {
  value       = join("", aws_kms_alias.cloudtrail[*].arn)
  description = "The Amazon Resource Name (ARN) of the module-created KMS key alias."
}

output "cloudwatch_log_group_arn" {
  value       = join("", aws_cloudwatch_log_group.cloudtrail[*].arn)
  description = "The Amazon Resource Name (ARN) of the CloudWatch Log Group."
}

output "cloudwatch_log_group_name" {
  value       = join("", aws_cloudwatch_log_group.cloudtrail[*].name)
  description = "The name of the CloudWatch Log Group."
}

output "iam_role_arn" {
  value       = join("", aws_iam_role.cloudtrail_cloudwatch_role[*].arn)
  description = "The Amazon Resource Name (ARN) of the IAM role used by CloudTrail to write to CloudWatch Logs."
}

output "iam_role_name" {
  value       = join("", aws_iam_role.cloudtrail_cloudwatch_role[*].name)
  description = "The name of the IAM role used by CloudTrail to write to CloudWatch Logs."
}

output "event_data_store_id" {
  value       = join("", aws_cloudtrail_event_data_store.default[*].id)
  description = "The name/ID of the CloudTrail Lake Event Data Store."
}

output "event_data_store_arn" {
  value       = join("", aws_cloudtrail_event_data_store.default[*].arn)
  description = "The Amazon Resource Name (ARN) of the CloudTrail Lake Event Data Store."
}
