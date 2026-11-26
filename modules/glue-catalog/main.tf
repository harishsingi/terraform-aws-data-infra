# ---------------------------------------------------------------------------
# Glue catalog: one database, one crawler over the curated zone.
# The crawler is the single source of truth for table schemas; Athena and
# BI tools read the catalog, never raw bucket listings.
# ---------------------------------------------------------------------------

resource "aws_glue_catalog_database" "this" {
  name        = var.database_name
  description = "Catalog for ${var.name_prefix} curated data"
}

resource "aws_glue_crawler" "curated" {
  name          = "${var.name_prefix}-curated-crawler"
  database_name = aws_glue_catalog_database.this.name
  role          = var.glue_role_arn
  schedule      = var.crawler_schedule

  s3_target {
    path = "s3://${var.curated_bucket_id}/"
  }

  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "DEPRECATE_IN_DATABASE"
  }

  tags = var.tags
}
