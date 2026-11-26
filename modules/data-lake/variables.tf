variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "bucket_suffix" {
  description = "Random suffix appended to bucket names for global uniqueness."
  type        = string
}

variable "raw_retention_days" {
  description = "Days before raw objects transition to Infrequent Access."
  type        = number
}

variable "quarantine_expiry_days" {
  description = "Days before quarantined objects expire."
  type        = number
}

variable "force_destroy_buckets" {
  description = "Allow destroy of non-empty buckets."
  type        = bool
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection where supported."
  type        = bool
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
