output "raw_bucket" {
  description = "Raw-zone S3 bucket."
  value       = module.data_lake.raw_bucket_id
}

output "curated_bucket" {
  description = "Curated-zone S3 bucket."
  value       = module.data_lake.curated_bucket_id
}

output "artifacts_bucket" {
  description = "Artifacts S3 bucket (Glue scripts, Athena results, EMR logs)."
  value       = module.data_lake.artifacts_bucket_id
}

output "quarantine_bucket" {
  description = "Quarantine S3 bucket for rejected files."
  value       = module.data_lake.quarantine_bucket_id
}

output "glue_database" {
  description = "Glue catalog database name."
  value       = module.glue_catalog.database_name
}

output "glue_crawler" {
  description = "Glue crawler name for the curated zone."
  value       = module.glue_catalog.crawler_name
}

output "lambda_function" {
  description = "Ingestion validator Lambda function name."
  value       = module.ingestion_lambda.function_name
}

output "emr_cluster_id" {
  description = "EMR cluster id."
  value       = module.compute_emr.cluster_id
}

output "athena_workgroup" {
  description = "Athena workgroup name."
  value       = module.athena.workgroup_name
}

output "alarm_topic_arn" {
  description = "SNS topic ARN for monitoring alarms."
  value       = module.monitoring.alarm_topic_arn
}
