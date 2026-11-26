# Runbook

## Deploy

```bash
export AWS_PROFILE=my-dev-profile
make tf-init
make tf-plan ENV=dev
make tf-apply ENV=dev
```

## Verify a deploy

1. `aws s3 ls` — four buckets exist: raw, curated, artifacts, quarantine.
2. Upload a synthetic JSONL file to `s3://<raw>/landing/test.jsonl`
   and confirm it appears in curated (valid) or quarantine (invalid).
3. `aws athena list-work-groups` — the `<project>-<env>-wg` workgroup
   exists with `EnforceWorkGroupConfiguration` true.
4. `aws emr list-clusters --active` — the cluster is `WAITING`.

## A file lands in quarantine

1. Read the Lambda logs: `/aws/lambda/<project>-<env>-ingest-validator`.
2. The log line names the first problems found (up to 20).
3. Fix the source file and re-upload; do not hand-copy from
   quarantine to curated — the validator is the only path in.

## A Glue crawler run fails

1. The `glue-crawler-failed` EventBridge rule posts to the alarms SNS
   topic.
2. Check the crawler run history in the Glue console for the failing
   table.
3. Common cause: a new file in curated with a schema the crawler
   cannot reconcile. Quarantine the file, fix it, re-run the crawler.

## Athena spend alarm fires

1. Check the workgroup's query history for the heaviest queries.
2. If a single query is the cause, the per-query cutoff already
   cancelled it; find the author and fix the query (partition filter,
   column pruning).
3. If spend is broad-based, lower the per-query cutoff or raise the
   budget deliberately — never silently.

## Tear down

```bash
make tf-destroy ENV=dev
```

In prod, buckets are not force-destroyable and the cluster has
termination protection: empty the buckets and disable protection
first, deliberately, in two separate applies.
