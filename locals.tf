locals {
  name_prefix = "${var.project}-${var.environment}"

  glue_database_name = var.glue_database_name != "" ? var.glue_database_name : replace("${var.project}_${var.environment}", "-", "_")

  common_tags = {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "terraform"
  }
}
