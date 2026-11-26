variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "lambda_role_arn" {
  description = "IAM role ARN the Lambda assumes."
  type        = string
}

variable "raw_bucket_id" {
  description = "Raw-zone bucket id the Lambda watches."
  type        = string
}

variable "raw_bucket_arn" {
  description = "Raw-zone bucket ARN."
  type        = string
}

variable "curated_bucket_id" {
  description = "Curated-zone bucket id validated files move to."
  type        = string
}

variable "quarantine_bucket_id" {
  description = "Quarantine bucket id rejected files move to."
  type        = string
}

variable "timeout_seconds" {
  description = "Lambda timeout in seconds."
  type        = number
}

variable "memory_mb" {
  description = "Lambda memory in MB."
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
