# ---------------------------------------------------------------------------
# Athena workgroup for ad-hoc queries against the curated zone. Settings are
# enforced, so a query cannot bypass the encrypted results location or the
# spend limits by passing its own configuration.
# ---------------------------------------------------------------------------

resource "aws_athena_workgroup" "this" {
  name = "${var.name_prefix}-wg"

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true
    bytes_scanned_cutoff_per_query     = var.max_bytes_scanned_per_query

    result_configuration {
      output_location = "s3://${var.artifacts_bucket_id}/athena-results/"

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }

    engine_version {
      selected_engine_version = "Athena engine version 3"
    }
  }

  tags = var.tags
}
