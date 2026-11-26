variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "raw_bucket_arn" {
  description = "ARN of the raw-zone bucket."
  type        = string
}

variable "curated_bucket_arn" {
  description = "ARN of the curated-zone bucket."
  type        = string
}

variable "artifacts_bucket_arn" {
  description = "ARN of the artifacts bucket."
  type        = string
}

variable "quarantine_bucket_arn" {
  description = "ARN of the quarantine bucket."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
