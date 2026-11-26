"""Unit tests for the Lambda validator's pure validation logic.

Stdlib unittest only — no AWS account, no boto3 calls. Run with:
    python3 -m unittest discover -s lambda/tests -v
"""

import os
import sys
import unittest
from unittest.mock import MagicMock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import validator


class TestValidateLine(unittest.TestCase):
    def test_valid_record(self):
        line = '{"event_id": "e1", "event_time": "2026-11-25T00:00:00Z", "event_type": "order"}'
        self.assertEqual(validator.validate_line(line, 1), [])

    def test_not_json(self):
        problems = validator.validate_line("{not json", 3)
        self.assertEqual(len(problems), 1)
        self.assertIn("line 3", problems[0])

    def test_not_an_object(self):
        problems = validator.validate_line("[1, 2, 3]", 1)
        self.assertIn("not a JSON object", problems[0])

    def test_missing_required_field(self):
        problems = validator.validate_line('{"event_id": "e1"}', 2)
        self.assertEqual(len(problems), 2)
        self.assertTrue(any("event_time" in p for p in problems))
        self.assertTrue(any("event_type" in p for p in problems))

    def test_empty_required_field_counts_as_missing(self):
        problems = validator.validate_line(
            '{"event_id": "e1", "event_time": "", "event_type": "order"}', 1
        )
        self.assertTrue(any("event_time" in p for p in problems))


class TestValidateContent(unittest.TestCase):
    def test_valid_file(self):
        body = (
            b'{"event_id": "e1", "event_time": "2026-11-25T00:00:00Z", "event_type": "order"}\n'
            b'{"event_id": "e2", "event_time": "2026-11-25T00:01:00Z", "event_type": "click"}\n'
        )
        result = validator.validate_content(body)
        self.assertTrue(result.valid)
        self.assertEqual(result.records_checked, 2)

    def test_blank_lines_ignored(self):
        body = b'\n{"event_id": "e1", "event_time": "t", "event_type": "x"}\n\n'
        result = validator.validate_content(body)
        self.assertTrue(result.valid)
        self.assertEqual(result.records_checked, 1)

    def test_empty_file_invalid(self):
        result = validator.validate_content(b"")
        self.assertFalse(result.valid)
        self.assertIn("no records", result.errors[0])

    def test_not_utf8_invalid(self):
        result = validator.validate_content(b"\xff\xfe invalid")
        self.assertFalse(result.valid)

    def test_one_bad_line_fails_file(self):
        body = (
            b'{"event_id": "e1", "event_time": "t", "event_type": "x"}\n'
            b'{"event_id": "e2"}\n'
        )
        result = validator.validate_content(body)
        self.assertFalse(result.valid)
        self.assertEqual(result.records_checked, 2)

    def test_oversized_file_invalid(self):
        body = b"x" * (validator.MAX_FILE_BYTES + 1)
        result = validator.validate_content(body)
        self.assertFalse(result.valid)
        self.assertIn("over the", result.errors[0])


class TestDestinationFor(unittest.TestCase):
    def test_valid_goes_to_curated(self):
        self.assertEqual(
            validator.destination_for(validator.ValidationResult(valid=True)),
            "curated",
        )

    def test_invalid_goes_to_quarantine(self):
        self.assertEqual(
            validator.destination_for(
                validator.ValidationResult(valid=False, errors=["bad"])
            ),
            "quarantine",
        )


class TestHandler(unittest.TestCase):
    def test_handler_moves_valid_file_to_curated(self):
        mock_s3 = MagicMock()
        mock_s3.get_object.return_value = {
            "Body": MagicMock(
                read=lambda: b'{"event_id": "e1", "event_time": "t", "event_type": "x"}\n'
            )
        }
        validator.s3 = mock_s3
        validator.CURATED_BUCKET = "curated-bucket"
        validator.QUARANTINE_BUCKET = "quarantine-bucket"

        event = {
            "Records": [
                {
                    "s3": {
                        "bucket": {"name": "raw-bucket"},
                        "object": {"key": "landing/orders/2026-11-25.jsonl"},
                    }
                }
            ]
        }
        result = validator.handler(event, None)
        self.assertEqual(result["outcomes"][0]["status"], "curated")
        mock_s3.copy_object.assert_called_once()
        self.assertEqual(
            mock_s3.copy_object.call_args.kwargs["Bucket"], "curated-bucket"
        )
        mock_s3.delete_object.assert_called_once_with(
            Bucket="raw-bucket", Key="landing/orders/2026-11-25.jsonl"
        )

    def test_handler_moves_invalid_file_to_quarantine(self):
        mock_s3 = MagicMock()
        mock_s3.get_object.return_value = {
            "Body": MagicMock(read=lambda: b"not json\n")
        }
        validator.s3 = mock_s3
        validator.CURATED_BUCKET = "curated-bucket"
        validator.QUARANTINE_BUCKET = "quarantine-bucket"

        event = {
            "Records": [
                {
                    "s3": {
                        "bucket": {"name": "raw-bucket"},
                        "object": {"key": "landing/bad.jsonl"},
                    }
                }
            ]
        }
        result = validator.handler(event, None)
        self.assertEqual(result["outcomes"][0]["status"], "quarantine")
        self.assertEqual(
            mock_s3.copy_object.call_args.kwargs["Bucket"], "quarantine-bucket"
        )


if __name__ == "__main__":
    unittest.main()
