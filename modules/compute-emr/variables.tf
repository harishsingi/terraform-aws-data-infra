variable "name_prefix" {
  description = "Prefix for resource names (project-environment)."
  type        = string
}

variable "release_label" {
  description = "EMR release label."
  type        = string
}

variable "core_instance_count" {
  description = "Number of EMR core instances."
  type        = number
}

variable "core_instance_type" {
  description = "Instance type for EMR core nodes."
  type        = string
}

variable "task_instance_count" {
  description = "Number of EMR task instances (0 disables the task fleet)."
  type        = number
}

variable "use_spot_task_nodes" {
  description = "Use spot capacity for EMR task nodes."
  type        = bool
}

variable "service_role_arn" {
  description = "EMR service role ARN."
  type        = string
}

variable "ec2_role_profile_arn" {
  description = "EMR EC2 instance profile ARN."
  type        = string
}

variable "curated_bucket_id" {
  description = "Curated-zone bucket id (Spark reads/writes here)."
  type        = string
}

variable "artifacts_bucket_id" {
  description = "Artifacts bucket id (EMR log URI)."
  type        = string
}

variable "enable_deletion_protection" {
  description = "Enable termination protection on the cluster."
  type        = bool
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
