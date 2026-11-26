variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "alarm_email" {
  description = "Email subscribed to the alarm SNS topic. Empty disables the subscription."
  type        = string
}

variable "lambda_function_name" {
  description = "Lambda function name to alarm on."
  type        = string
}

variable "glue_crawler_name" {
  description = "Glue crawler name to alarm on."
  type        = string
}

variable "athena_workgroup_name" {
  description = "Athena workgroup name to alarm on."
  type        = string
}

variable "athena_bytes_scanned_cutoff" {
  description = "Workgroup-wide bytes-scanned budget in bytes; alarms when approached."
  type        = number
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
