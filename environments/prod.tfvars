# Production environment — larger footprint, protected against accidents.
environment                = "prod"
aws_region                 = "us-east-1"
force_destroy_buckets      = false
enable_deletion_protection = true
log_retention_days         = 90

emr_core_instance_count = 3
emr_core_instance_type  = "m5.2xlarge"
emr_task_instance_count = 2
emr_use_spot_task_nodes = true

athena_max_bytes_scanned_per_query    = 53687091200   # 50 GiB
athena_workgroup_bytes_scanned_cutoff = 5497558138880 # 5 TiB

# alarm_email = "data-platform-alerts@example.com"
