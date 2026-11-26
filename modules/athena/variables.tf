variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "artifacts_bucket_id" {
  description = "Artifacts bucket id where Athena writes query results."
  type        = string
}

variable "max_bytes_scanned_per_query" {
  description = "Per-query data-scanned limit in bytes (Athena cancels queries past it)."
  type        = number
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
