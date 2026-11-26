# Development environment — cheap defaults, easy teardown.
environment                = "dev"
aws_region                 = "us-east-1"
force_destroy_buckets      = true
enable_deletion_protection = false
log_retention_days         = 7

emr_core_instance_count = 1
emr_core_instance_type  = "m5.xlarge"
emr_task_instance_count = 0
emr_use_spot_task_nodes = false

athena_max_bytes_scanned_per_query    = 10737418240   # 10 GiB
athena_workgroup_bytes_scanned_cutoff = 1099511627776 # 1 TiB

# alarm_email = "you@example.com"
