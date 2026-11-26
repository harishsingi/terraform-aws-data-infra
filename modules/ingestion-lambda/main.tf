# ---------------------------------------------------------------------------
# Ingestion validator Lambda: fires on every object created in the raw
# bucket, validates it (see ../../lambda/validator.py), and moves it to
# curated or quarantine. The package is built by archive_file from the
# source directory, so a code change re-deploys the function.
# ---------------------------------------------------------------------------

data "archive_file" "validator" {
  type        = "zip"
  source_dir  = "${path.module}/../../lambda"
  output_path = "${path.module}/../../lambda/build/validator.zip"

  excludes = ["tests", "__pycache__"]
}

resource "aws_lambda_function" "validator" {
  function_name = "${var.name_prefix}-ingest-validator"
  role          = var.lambda_role_arn
  handler       = "validator.handler"
  runtime       = "python3.12"
  timeout       = var.timeout_seconds
  memory_size   = var.memory_mb

  filename         = data.archive_file.validator.output_path
  source_code_hash = data.archive_file.validator.output_base64sha256

  environment {
    variables = {
      CURATED_BUCKET    = var.curated_bucket_id
      QUARANTINE_BUCKET = var.quarantine_bucket_id
    }
  }

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "validator" {
  name              = "/aws/lambda/${aws_lambda_function.validator.function_name}"
  retention_in_days = var.log_retention_days

  tags = var.tags
}

resource "aws_lambda_permission" "s3_invoke" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.validator.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = var.raw_bucket_arn
}

resource "aws_s3_bucket_notification" "raw" {
  bucket = var.raw_bucket_id

  lambda_function {
    lambda_function_arn = aws_lambda_function.validator.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "landing/"
    filter_suffix       = ".jsonl"
  }

  depends_on = [aws_lambda_permission.s3_invoke]
}
