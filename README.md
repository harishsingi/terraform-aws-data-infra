# Terraform for an AWS data platform

Composable Terraform for a small, production-shaped AWS data platform:
an S3 data lake (raw / curated / artifacts), a Glue catalog, an EMR
cluster for Spark, an event-driven Lambda validator, an Athena
workgroup, and CloudWatch monitoring, all wired together with
least-privilege IAM and cost guardrails.

This is the shape of infrastructure I have built and operated for
analytics teams: one root module, one module per concern, environments
as tfvars, and tests that run without an AWS account. Nothing here
touches real data, real accounts, or any employer's systems; the
sample data is synthetic and the defaults are sized for a dev account.

## Architecture

```mermaid
flowchart LR
    SRC[Sources] --> RAW[S3 raw]
    RAW --> LAM[Lambda validator]
    LAM -->|valid| CUR[S3 curated]
    LAM -->|invalid| QUAR[S3 quarantine]
    CUR --> EMR[EMR Spark]
    EMR --> GOLD[S3 gold / marts]
    GOLD --> CAT[Glue Catalog]
    CAT --> ATH[Athena workgroup]
    ATH --> BI[BI / ad-hoc SQL]
    LAM -.-> MON[CloudWatch alarms]
    EMR -.-> MON
```

## What's inside

| Module | What it provisions |
| --- | --- |
| `modules/data-lake` | S3 buckets: raw, curated, artifacts, quarantine; versioning, SSE, lifecycle, public-access block |
| `modules/glue-catalog` | Glue database + crawler over the curated zone |
| `modules/iam` | Glue, Lambda, and EMR service roles with least-privilege policies |
| `modules/compute-emr` | EMR cluster (managed scaling, security configuration, EBS encryption) |
| `modules/ingestion-lambda` | Lambda validator + S3 event notification, packaged with `archive_file` |
| `modules/athena` | Athena workgroup with enforced config, encrypted results, per-query limits |
| `modules/monitoring` | CloudWatch log groups, alarms, and an SNS topic for failures |

## Quick start

```bash
# 1. Configure credentials (any standard AWS auth chain works)
export AWS_PROFILE=my-dev-profile

# 2. Initialise and check the plan for dev
make tf-init
make tf-plan ENV=dev        # uses environments/dev.tfvars

# 3. Deploy
make tf-apply ENV=dev

# 4. Tear down when done (buckets are force-destroyed only in dev)
make tf-destroy ENV=dev
```

No AWS account is needed to run the checks:

```bash
make test        # Lambda unit tests (stdlib unittest)
make tf-validate # terraform fmt + validate + terraform test (mock provider)
```

## Environments

| Environment | Difference |
| --- | --- |
| `dev` | Small EMR footprint, 7-day log retention, buckets force-destroyable, cheap defaults |
| `prod` | Larger EMR cluster, 90-day retention, deletion protection on, stricter Athena limits |

Switch with `ENV=dev|prod` on any `make tf-*` target. All tunables live
in `variables.tf`; environment files only override values.

## Cost guardrails

- Athena workgroup enforces a per-query data-scanned limit and a
  workgroup-wide bytes-scanned budget (`variables.tf`).
- S3 lifecycle rules move raw data to Infrequent Access after 30 days
  and expire quarantine objects after 90 days.
- EMR uses managed scaling with a small core fleet and spot capacity
  for task nodes in prod.
- CloudWatch alarms fire on Lambda errors, Glue job failures, and
  Athena spend, so a runaway job is visible before the bill is.

## Repository layout

```
.
├── main.tf / variables.tf / outputs.tf / locals.tf   # root composition
├── providers.tf / versions.tf                       # AWS provider pin
├── modules/                                         # one module per concern
├── lambda/                                          # validator source + unit tests
├── environments/                                    # dev.tfvars, prod.tfvars
├── tests/                                           # terraform test (mock provider)
├── scripts/validate.sh                              # fmt + validate + test
└── docs/                                            # design notes
```

## Design notes

- **Medallion zones, not one bucket.** Raw, curated, and gold live in
  separate buckets so a bad write or a bad lifecycle rule cannot take
  out the whole lake. Quarantine is its own bucket, never a prefix.
- **Least privilege by construction.** Each service role can only touch
  the buckets and actions it needs; the Lambda cannot write to curated
  directly, it can only move objects through the validator path.
- **Enforced Athena config.** `enforce_workgroup_configuration` is on,
  so a query cannot bypass the encrypted results location or the
  spend limits by passing its own settings.
- **No secrets in state-adjacent files.** tfvars hold sizes and names
  only; credentials come from the environment, never from this repo.

## Checks before you deploy

```bash
make tf-validate   # fmt, validate, terraform test
make test          # Lambda unit tests
terraform plan -var-file=environments/dev.tfvars
```

See `docs/design.md` for the longer rationale, and
`docs/runbook.md` for the deploy / incident checklist.
