# Terraform tests — run with `terraform test`. The AWS provider is mocked,
# so no credentials or account are needed. These tests assert the wiring
# (names, tags, guardrails), not AWS behaviour.

mock_provider "aws" {}
mock_provider "random" {}
mock_provider "archive" {}

variables {
  project     = "data-infra"
  environment = "dev"
  aws_region  = "us-east-1"
}

run "athena_workgroup_enforces_config" {
  command = plan

  assert {
    condition     = module.athena.workgroup_name == "data-infra-dev-wg"
    error_message = "Athena workgroup name did not follow the naming pattern."
  }
}

run "glue_database_name_derived" {
  command = plan

  assert {
    condition     = module.glue_catalog.database_name == "data_infra_dev"
    error_message = "Glue database name was not derived from project and environment."
  }
}

run "emr_cluster_named_for_project" {
  command = plan

  assert {
    condition     = module.compute_emr.cluster_name == "data-infra-dev-spark"
    error_message = "EMR cluster name did not follow the naming pattern."
  }
}

run "lambda_function_named_for_project" {
  command = plan

  assert {
    condition     = module.ingestion_lambda.function_name == "data-infra-dev-ingest-validator"
    error_message = "Lambda function name did not follow the naming pattern."
  }
}

run "alarm_topic_named_for_project" {
  command = plan

  assert {
    condition     = module.monitoring.alarm_topic_name == "data-infra-dev-alarms"
    error_message = "Monitoring alarm topic name did not follow the naming pattern."
  }
}
