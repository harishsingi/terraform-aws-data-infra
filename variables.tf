variable "project" {
  description = "Short project slug used in resource names. Keep it lowercase, letters and hyphens only."
  type        = string
  default     = "data-infra"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,31}$", var.project))
    error_message = "project must be 3-32 chars, lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name (dev or prod). Drives retention, sizing, and deletion protection."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "owner" {
  description = "Owner tag applied to every resource."
  type        = string
  default     = "data-platform"
}

# --- Data lake ---

variable "raw_retention_days" {
  description = "Days before raw objects transition to Infrequent Access."
  type        = number
  default     = 30

  validation {
    condition     = var.raw_retention_days >= 0
    error_message = "raw_retention_days must be >= 0."
  }
}

variable "quarantine_expiry_days" {
  description = "Days before quarantined objects expire. Quarantine is not an archive."
  type        = number
  default     = 90
}

variable "force_destroy_buckets" {
  description = "Allow terraform destroy to delete non-empty buckets. True in dev, must be false in prod."
  type        = bool
  default     = true
}

# --- Glue ---

variable "glue_database_name" {
  description = "Glue catalog database name. Leave empty to derive from project/environment."
  type        = string
  default     = ""
}

variable "glue_crawler_schedule" {
  description = "Cron expression for the Glue crawler over the curated zone."
  type        = string
  default     = "cron(0 2 * * ? *)" # daily 02:00 UTC
}

# --- EMR ---

variable "emr_release_label" {
  description = "EMR release label."
  type        = string
  default     = "emr-7.2.0"
}

variable "emr_core_instance_count" {
  description = "Number of EMR core instances."
  type        = number
  default     = 2
}

variable "emr_core_instance_type" {
  description = "Instance type for EMR core nodes."
  type        = string
  default     = "m5.xlarge"
}

variable "emr_use_spot_task_nodes" {
  description = "Use spot capacity for EMR task nodes (prod cost saving)."
  type        = bool
  default     = false
}

variable "emr_task_instance_count" {
  description = "Number of EMR task instances (0 disables the task fleet)."
  type        = number
  default     = 0
}

# --- Lambda ---

variable "lambda_timeout_seconds" {
  description = "Timeout for the ingestion validator Lambda."
  type        = number
  default     = 60
}

variable "lambda_memory_mb" {
  description = "Memory for the ingestion validator Lambda."
  type        = number
  default     = 256
}

# --- Athena ---

variable "athena_max_bytes_scanned_per_query" {
  description = "Per-query data-scanned limit in bytes for the Athena workgroup."
  type        = number
  default     = 10737418240 # 10 GiB
}

variable "athena_workgroup_bytes_scanned_cutoff" {
  description = "Workgroup-wide bytes-scanned cutoff in bytes; queries are cancelled past it."
  type        = number
  default     = 1099511627776 # 1 TiB
}

# --- Monitoring ---

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 7
}

variable "alarm_email" {
  description = "Email subscribed to the alarm SNS topic. Empty disables the subscription."
  type        = string
  default     = ""
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection on stateful resources (prod)."
  type        = bool
  default     = false
}
