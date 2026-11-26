# Random suffix keeps bucket names globally unique without baking an
# account id into the configuration.
resource "random_string" "bucket_suffix" {
  length  = 6
  special = false
  upper   = false
}

module "data_lake" {
  source = "./modules/data-lake"

  name_prefix                = local.name_prefix
  bucket_suffix              = random_string.bucket_suffix.result
  raw_retention_days         = var.raw_retention_days
  quarantine_expiry_days     = var.quarantine_expiry_days
  force_destroy_buckets      = var.force_destroy_buckets
  enable_deletion_protection = var.enable_deletion_protection
  tags                       = local.common_tags
}

module "iam" {
  source = "./modules/iam"

  name_prefix           = local.name_prefix
  raw_bucket_arn        = module.data_lake.raw_bucket_arn
  curated_bucket_arn    = module.data_lake.curated_bucket_arn
  artifacts_bucket_arn  = module.data_lake.artifacts_bucket_arn
  quarantine_bucket_arn = module.data_lake.quarantine_bucket_arn
  tags                  = local.common_tags
}

module "glue_catalog" {
  source = "./modules/glue-catalog"

  name_prefix       = local.name_prefix
  database_name     = local.glue_database_name
  curated_bucket_id = module.data_lake.curated_bucket_id
  glue_role_arn     = module.iam.glue_role_arn
  crawler_schedule  = var.glue_crawler_schedule
  tags              = local.common_tags
}

module "ingestion_lambda" {
  source = "./modules/ingestion-lambda"

  name_prefix          = local.name_prefix
  lambda_role_arn      = module.iam.lambda_role_arn
  raw_bucket_id        = module.data_lake.raw_bucket_id
  raw_bucket_arn       = module.data_lake.raw_bucket_arn
  curated_bucket_id    = module.data_lake.curated_bucket_id
  quarantine_bucket_id = module.data_lake.quarantine_bucket_id
  timeout_seconds      = var.lambda_timeout_seconds
  memory_mb            = var.lambda_memory_mb
  log_retention_days   = var.log_retention_days
  tags                 = local.common_tags
}

module "compute_emr" {
  source = "./modules/compute-emr"

  name_prefix                = local.name_prefix
  release_label              = var.emr_release_label
  core_instance_count        = var.emr_core_instance_count
  core_instance_type         = var.emr_core_instance_type
  task_instance_count        = var.emr_task_instance_count
  use_spot_task_nodes        = var.emr_use_spot_task_nodes
  service_role_arn           = module.iam.emr_service_role_arn
  ec2_role_profile_arn       = module.iam.emr_ec2_instance_profile_arn
  curated_bucket_id          = module.data_lake.curated_bucket_id
  artifacts_bucket_id        = module.data_lake.artifacts_bucket_id
  enable_deletion_protection = var.enable_deletion_protection
  tags                       = local.common_tags
}

module "athena" {
  source = "./modules/athena"

  name_prefix                 = local.name_prefix
  artifacts_bucket_id         = module.data_lake.artifacts_bucket_id
  max_bytes_scanned_per_query = var.athena_max_bytes_scanned_per_query
  tags                        = local.common_tags
}

module "monitoring" {
  source = "./modules/monitoring"

  name_prefix                 = local.name_prefix
  alarm_email                 = var.alarm_email
  lambda_function_name        = module.ingestion_lambda.function_name
  glue_crawler_name           = module.glue_catalog.crawler_name
  athena_workgroup_name       = module.athena.workgroup_name
  athena_bytes_scanned_cutoff = var.athena_workgroup_bytes_scanned_cutoff
  log_retention_days          = var.log_retention_days
  tags                        = local.common_tags
}
