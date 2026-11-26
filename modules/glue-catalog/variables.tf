variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "database_name" {
  description = "Glue catalog database name."
  type        = string
}

variable "curated_bucket_id" {
  description = "Curated-zone bucket id the crawler scans."
  type        = string
}

variable "glue_role_arn" {
  description = "IAM role ARN the crawler assumes."
  type        = string
}

variable "crawler_schedule" {
  description = "Cron expression for the crawler."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
