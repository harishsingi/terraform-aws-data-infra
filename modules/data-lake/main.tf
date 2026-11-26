# ---------------------------------------------------------------------------
# Data lake buckets: raw / curated / artifacts / quarantine.
# Separate buckets (not prefixes) so a bad lifecycle rule or policy on one
# zone cannot take out the others. All buckets: versioned, SSE-S3
# encrypted, public access blocked, tagged.
# ---------------------------------------------------------------------------

locals {
  buckets = {
    raw = {
      purpose = "Landing zone for unvalidated source files"
    }
    curated = {
      purpose = "Validated, catalogued data ready for transform"
    }
    artifacts = {
      purpose = "Glue scripts, Athena results, EMR logs"
    }
    quarantine = {
      purpose = "Rejected files, held apart for inspection"
    }
  }
}

resource "aws_s3_bucket" "this" {
  for_each = local.buckets

  bucket        = "${var.name_prefix}-${each.key}-${var.bucket_suffix}"
  force_destroy = var.force_destroy_buckets

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-${each.key}"
    Purpose = each.value.purpose
  })
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Raw data ages out of Standard after N days; it is never deleted by
# lifecycle, only transitioned — deletion is a deliberate decision.
resource "aws_s3_bucket_lifecycle_configuration" "raw" {
  bucket = aws_s3_bucket.this["raw"].id

  rule {
    id     = "transition-to-ia"
    status = "Enabled"

    filter {}

    transition {
      days          = var.raw_retention_days
      storage_class = "STANDARD_IA"
    }

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
}

# Quarantine is not an archive: rejected files expire so a forgotten bad
# file cannot sit there indefinitely.
resource "aws_s3_bucket_lifecycle_configuration" "quarantine" {
  bucket = aws_s3_bucket.this["quarantine"].id

  rule {
    id     = "expire-quarantined"
    status = "Enabled"

    filter {}

    expiration {
      days = var.quarantine_expiry_days
    }
  }
}
