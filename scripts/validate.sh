#!/usr/bin/env bash
# fmt + validate + terraform test. No AWS credentials needed.
# Terraform must be on PATH, or set TF_BIN to its location.
set -euo pipefail
cd "$(dirname "$0")/.."
TF_BIN="${TF_BIN:-terraform}"

echo "== terraform fmt -check -recursive =="
"$TF_BIN" fmt -check -recursive

echo "== terraform init (backend disabled, local only) =="
"$TF_BIN" init -backend=false -input=false >/dev/null

echo "== terraform validate =="
"$TF_BIN" validate

echo "== terraform test =="
"$TF_BIN" test

echo "OK: fmt, validate, and terraform test all passed."
