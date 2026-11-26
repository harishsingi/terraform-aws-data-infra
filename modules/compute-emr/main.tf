# ---------------------------------------------------------------------------
# EMR cluster for Spark workloads: managed scaling, encrypted local disks
# (KMS) and EBS volumes, logs to the artifacts bucket. Task nodes are an
# optional separate instance group and can run on spot in prod.
# Termination protection follows the environment.
# ---------------------------------------------------------------------------

resource "aws_kms_key" "emr_local_disk" {
  description             = "EMR local disk encryption for ${var.name_prefix}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = var.tags
}

resource "aws_kms_alias" "emr_local_disk" {
  name          = "alias/${var.name_prefix}-emr-disk"
  target_key_id = aws_kms_key.emr_local_disk.key_id
}

resource "aws_emr_security_configuration" "this" {
  name = "${var.name_prefix}-emr-security"

  configuration = jsonencode({
    EncryptionConfiguration = {
      EnableAtRestEncryption    = true
      EnableInTransitEncryption = false
      AtRestEncryptionConfiguration = {
        S3EncryptionConfiguration = {
          EncryptionMode = "SSE-S3"
        }
        LocalDiskEncryptionConfiguration = {
          EncryptionKeyProviderType = "AwsKms"
          AwsKmsKey                 = aws_kms_key.emr_local_disk.arn
        }
      }
    }
  })
}

resource "aws_emr_cluster" "this" {
  name          = "${var.name_prefix}-spark"
  release_label = var.release_label
  applications  = ["Spark", "Hadoop", "Hive"]

  termination_protection            = var.enable_deletion_protection
  keep_job_flow_alive_when_no_steps = true
  unhealthy_node_replacement        = true
  ebs_root_volume_size              = 30

  service_role           = var.service_role_arn
  security_configuration = aws_emr_security_configuration.this.name

  log_uri = "s3://${var.artifacts_bucket_id}/emr-logs/"

  ec2_attributes {
    instance_profile = var.ec2_role_profile_arn
  }

  master_instance_group {
    instance_type  = var.core_instance_type
    instance_count = 1
  }

  core_instance_group {
    instance_type  = var.core_instance_type
    instance_count = var.core_instance_count

    ebs_config {
      size                 = 100
      type                 = "gp3"
      volumes_per_instance = 1
    }
  }

  configurations_json = jsonencode([
    {
      Classification = "spark-defaults"
      Properties = {
        "spark.sql.catalogImplementation" = "hive"
        "spark.sql.warehouse.dir"         = "s3://${var.curated_bucket_id}/warehouse/"
      }
    },
    {
      Classification = "spark-hive-site"
      Properties = {
        "hive.metastore.client.factory.class" = "com.amazonaws.glue.catalog.metastore.AWSGlueDataCatalogHiveClientFactory"
      }
    },
  ])

  tags = var.tags

  lifecycle {
    ignore_changes = [step]
  }
}

# Managed scaling caps the fleet so a bad query cannot scale the cluster
# to the account limit.
resource "aws_emr_managed_scaling_policy" "this" {
  cluster_id = aws_emr_cluster.this.id

  compute_limits {
    unit_type                       = "Instances"
    minimum_capacity_units          = var.core_instance_count + 1
    maximum_capacity_units          = var.core_instance_count + var.task_instance_count + 5
    maximum_core_capacity_units     = var.core_instance_count + 1
    maximum_ondemand_capacity_units = var.core_instance_count + 1
  }
}

# Task nodes hold no HDFS data, so they can run on spot in prod. Created
# as a separate instance group because the cluster resource itself only
# defines master and core groups.
resource "aws_emr_instance_group" "task" {
  count = var.task_instance_count > 0 ? 1 : 0

  cluster_id     = aws_emr_cluster.this.id
  instance_type  = var.core_instance_type
  instance_count = var.task_instance_count
  bid_price      = var.use_spot_task_nodes ? "0.10" : null

  ebs_config {
    size                 = 100
    type                 = "gp3"
    volumes_per_instance = 1
  }
}
