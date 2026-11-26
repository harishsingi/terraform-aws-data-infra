"""Ingestion validator Lambda.

Fires on every object created under ``landing/`` in the raw bucket, checks
that the file is well-formed newline-delimited JSON with the required
fields, and moves it to the curated bucket (valid) or the quarantine
bucket (invalid). Every outcome is logged and emitted as a CloudWatch
metric dimension through structured logs.

Runs on the standard library only; boto3 is provided by the Lambda
runtime. No AWS account is needed to test the validation logic — see
``tests/test_validator.py``.
"""

from __future__ import annotations

import json
import logging
import os
from dataclasses import dataclass, field
from typing import Any

try:
    import boto3
except ImportError:  # plain checkout without boto3; tests inject a mock
    boto3 = None  # type: ignore[assignment]

logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

# The S3 client is created lazily: boto3 ships with the Lambda runtime,
# but it is not installed in a plain checkout, and the unit tests inject a
# mock here instead. Tests set validator.s3 directly.
s3 = None


def _s3_client():
    """Return the S3 client, creating it on first use."""
    global s3
    if s3 is None:
        if boto3 is None:
            raise RuntimeError("boto3 is required to talk to S3")
        s3 = boto3.client("s3")
    return s3

CURATED_BUCKET = os.environ.get("CURATED_BUCKET", "")
QUARANTINE_BUCKET = os.environ.get("QUARANTINE_BUCKET", "")

REQUIRED_FIELDS = ("event_id", "event_time", "event_type")
MAX_FILE_BYTES = 100 * 1024 * 1024  # 100 MiB — larger files go to quarantine


@dataclass
class ValidationResult:
    """Outcome of validating one file."""

    valid: bool
    records_checked: int = 0
    errors: list[str] = field(default_factory=list)

    @property
    def error_summary(self) -> str:
        return "; ".join(self.errors[:5])


def validate_line(line: str, line_no: int) -> list[str]:
    """Validate one JSONL record. Returns a list of problems (empty = ok)."""
    problems: list[str] = []
    try:
        record = json.loads(line)
    except json.JSONDecodeError as exc:
        return [f"line {line_no}: not valid JSON ({exc.msg})"]
    if not isinstance(record, dict):
        return [f"line {line_no}: record is not a JSON object"]
    for required in REQUIRED_FIELDS:
        if required not in record or record[required] in (None, ""):
            problems.append(f"line {line_no}: missing required field '{required}'")
    return problems


def validate_content(content: bytes) -> ValidationResult:
    """Validate the whole file body. Pure function — no AWS calls."""
    if len(content) > MAX_FILE_BYTES:
        return ValidationResult(
            valid=False,
            errors=[f"file is {len(content)} bytes, over the {MAX_FILE_BYTES} byte limit"],
        )
    try:
        text = content.decode("utf-8")
    except UnicodeDecodeError:
        return ValidationResult(valid=False, errors=["file is not valid UTF-8"])

    errors: list[str] = []
    records = 0
    for line_no, line in enumerate(text.splitlines(), start=1):
        if not line.strip():
            continue
        records += 1
        errors.extend(validate_line(line, line_no))
        if len(errors) >= 20:
            errors.append("...stopping after 20 problems")
            break
    if records == 0:
        errors.append("file contains no records")
    return ValidationResult(valid=len(errors) == 0, records_checked=records, errors=errors)


def destination_for(result: ValidationResult) -> str:
    """Bucket a file lands in after validation."""
    return "curated" if result.valid else "quarantine"


def handler(event: dict[str, Any], context: Any) -> dict[str, Any]:
    """S3 event handler. Returns a per-record outcome summary."""
    outcomes: list[dict[str, Any]] = []
    for s3_record in event.get("Records", []):
        s3_info = s3_record.get("s3", {})
        bucket = s3_info.get("bucket", {}).get("name", "")
        key = s3_info.get("object", {}).get("key", "")
        outcome: dict[str, Any] = {"bucket": bucket, "key": key}
        try:
            client = _s3_client()
            body = client.get_object(Bucket=bucket, Key=key)["Body"].read()
            result = validate_content(body)
            target_bucket = (
                CURATED_BUCKET if result.valid else QUARANTINE_BUCKET
            )
            target_key = key.removeprefix("landing/") if result.valid else key
            client.copy_object(
                Bucket=target_bucket,
                Key=target_key,
                CopySource={"Bucket": bucket, "Key": key},
            )
            client.delete_object(Bucket=bucket, Key=key)
            outcome.update(
                {
                    "status": destination_for(result),
                    "records_checked": result.records_checked,
                    "errors": result.error_summary,
                }
            )
            logger.info(
                "validated s3://%s/%s -> %s (%d records, errors: %s)",
                bucket,
                key,
                outcome["status"],
                result.records_checked,
                result.error_summary or "none",
            )
        except Exception as exc:  # keep one bad file from failing the batch
            logger.exception("failed to process s3://%s/%s", bucket, key)
            outcome.update({"status": "error", "errors": str(exc)})
        outcomes.append(outcome)
    return {"outcomes": outcomes}
