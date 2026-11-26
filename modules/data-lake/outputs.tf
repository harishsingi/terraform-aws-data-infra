output "raw_bucket_id" {
  value = aws_s3_bucket.this["raw"].id
}

output "raw_bucket_arn" {
  value = aws_s3_bucket.this["raw"].arn
}

output "curated_bucket_id" {
  value = aws_s3_bucket.this["curated"].id
}

output "curated_bucket_arn" {
  value = aws_s3_bucket.this["curated"].arn
}

output "artifacts_bucket_id" {
  value = aws_s3_bucket.this["artifacts"].id
}

output "artifacts_bucket_arn" {
  value = aws_s3_bucket.this["artifacts"].arn
}

output "quarantine_bucket_id" {
  value = aws_s3_bucket.this["quarantine"].id
}

output "quarantine_bucket_arn" {
  value = aws_s3_bucket.this["quarantine"].arn
}
