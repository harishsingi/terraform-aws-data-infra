# Design notes

## Why separate buckets per zone

A single bucket with `raw/`, `curated/`, and `gold/` prefixes is the
common shortcut, and it is also how a bad lifecycle rule or a bad bucket
policy takes out the whole lake at once. Separate buckets give each zone
its own lifecycle, its own policy, and its own blast radius. The extra
cost is zero; the extra safety is real.

## Why the Lambda moves files instead of the writer writing curated

The writer of a raw file is an untrusted source by definition. The
validator is the only path into curated: it reads the raw object, checks
it, and copies it. The Lambda role cannot write curated directly except
through that copy, and it cannot write raw at all. A bad file can only
ever land in quarantine.

## Why the crawler, not the ETL job, owns the catalog

If the Spark job creates tables as a side effect, the catalog drifts
with every job change. The crawler runs on a schedule over the curated
zone and is the single writer of table definitions; Athena and BI read
the catalog, never bucket listings. The crawler's `UPDATE_IN_DATABASE`
/ `DEPRECATE_IN_DATABASE` policy means a schema change updates the
table instead of failing the run, and a deleted source deprecates the
table instead of silently dropping it.

## Why EMR managed scaling with a small core fleet

Core nodes hold HDFS data, so they are on-demand and sized for the
steady state. Task nodes hold no data, so they can be spot in prod.
Managed scaling caps the fleet, so a bad query cannot scale the
cluster to the account limit.

## Cost controls, in order of strength

1. Athena per-query bytes-scanned cutoff (hard stop, cancels queries).
2. CloudWatch alarm at 80% of the workgroup budget (early warning).
3. S3 lifecycle transitions and quarantine expiry (storage cost).
4. EMR managed scaling caps (compute cost).

## What this stack deliberately does not do

- No VPC: the cluster runs in the default VPC. A production deployment
  should add a private VPC with S3 endpoints (see the runbook).
- No KMS CMK: SSE-S3 is the default. Swap in a customer-managed key
  per bucket when key rotation or cross-account access is required.
- No remote state by default: the S3 backend block in `versions.tf`
  is commented out until a state bucket exists. Never store state in
  a bucket this stack manages.
- No in-transit encryption on EMR: it needs a TLS certificate provider.
  Add `InTransitEncryptionConfiguration` before turning it on.
